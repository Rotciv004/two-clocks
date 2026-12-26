"""Read Connect state, group offsets and original Debezium messages without committing."""

import json
import os
from time import monotonic, sleep
from urllib.request import urlopen

from confluent_kafka import Consumer, TopicPartition

from .replica import SOURCE, SINK, checkpoint, compare, require, snapshots

PREFIX = SOURCE["config"]["topic.prefix"] + "." + SOURCE["config"]["database.include.list"] + "."
GROUP = "connect-" + SINK["name"]


def check_tasks():
    for name in (SOURCE["name"], SINK["name"]):
        with urlopen(f"{os.environ['CONNECT_URL']}/connectors/{name}/status", timeout=5) as response:
            state = json.load(response)
        for obj in [state["connector"], *state["tasks"]]:
            if obj["state"] == "FAILED":
                trace = obj.get("trace", "").splitlines()
                reason = [line for line in trace if line.startswith("Caused by:")] or trace[:1]
                raise RuntimeError(f"{name} FAILED | {' '.join(reason)}")
            require(obj["state"] == "RUNNING", f"{name} | {obj['state']}")
        require(len(state["tasks"]) == 1, f"{name} | se așteaptă taskul 0")


def consumer(group):
    return Consumer({"bootstrap.servers": os.environ["BOOTSTRAP_SERVERS"], "group.id": group,
                     "enable.auto.commit": False, "enable.auto.offset.store": False,
                     "allow.auto.create.topics": False, "enable.partition.eof": False})


def offsets(reader, counts):
    # No subscribe/assign on the sink group. Only inspect committed positions.
    topics = reader.list_topics(timeout=5).topics
    partitions = []
    for name, count in counts.items():
        topic = PREFIX + name
        if not count and topic not in topics and not (name == "tc_write_context" and counts["tx_registry"] > 1):
            continue
        require(topic in topics and topics[topic].partitions, f"Aștept topicul {topic}")
        partitions.extend(TopicPartition(topic, p) for p in topics[topic].partitions)
    require(partitions, "Nu există partiții de verificat")
    result = []
    for tp in reader.committed(partitions, timeout=5):
        _, end = reader.get_watermark_offsets(tp, timeout=5)
        if end == 0 and not counts[tp.topic[len(PREFIX):]]:
            continue
        require(tp.offset == end and end > 0,
                f"{tp.topic}[{tp.partition}] | offset confirmat {tp.offset}, final {end}")
        result.append((tp.topic, tp.partition, end))
    return sorted(result)


def wait_sync(my, pg, stage=None, timeout=120):
    reader = consumer(GROUP)
    previous, start, last = None, monotonic(), ""
    try:
        while monotonic() - start < timeout:
            try:
                check_tasks()
                with snapshots(my, pg):
                    counts, hashes = compare(my, pg, verbose=False)
                positions = offsets(reader, counts)
                current = (hashes, positions)
                if previous == current:
                    check_tasks()
                    if stage:
                        with snapshots(my, pg):
                            fresh, check = compare(my, pg, verbose=False)
                            require(check == hashes, "Datele s-au schimbat în timpul verificării")
                            checkpoint(my, pg, fresh, stage)
                    print(f"PASS SYNC | {stage or 'curent'} | 2 comparații stabile | "
                          f"{sum(counts.values())} rânduri | {len(positions)} partiții | "
                          f"lag=0 | ambele taskuri RUNNING | {monotonic()-start:.2f} s")
                    return
                previous = current
                last = "Se confirmă stabilitatea datelor și a offseturilor"
            except ValueError as exc:
                previous = None
                if last != str(exc):
                    print(f"Aștept sincronizarea | {exc}")
                last = str(exc)
            sleep(2)
        raise TimeoutError(f"Sincronizare incompletă după {timeout} s | {last}")
    finally:
        reader.close()


def messages(table, first_only=False, *, include_tombstones=False):
    """The lab config creates one partition per table. Read a bounded range."""
    topic = PREFIX + table
    reader = consumer("two-clocks-read-only")
    try:
        info = reader.list_topics(timeout=5).topics.get(topic)
        require(info and set(info.partitions) == {0}, f"Lipsește partiția unică pentru {topic}")
        tp = TopicPartition(topic, 0)
        low, high = reader.get_watermark_offsets(tp, timeout=5)
        require(high > low, f"Topic gol {topic}")
        reader.assign([TopicPartition(topic, 0, low)])
        end = monotonic() + 30
        while monotonic() < end:
            msg = reader.poll(1)
            if msg is None:
                continue
            if msg.error():
                raise RuntimeError(msg.error())
            raw = msg.value()
            if raw is not None or include_tombstones:
                yield msg.offset(), json.loads(msg.key()), None if raw is None else json.loads(raw)
                if first_only:
                    return
            if msg.offset() + 1 >= high:
                return
        raise TimeoutError(f"Citire incompletă din {topic}")
    finally:
        reader.close()


def snapshot_event():
    (offset, key, value), = messages("contract_version", first_only=True)
    data = value["payload"]
    require(data["op"] == "r" and data["before"] is None and data["after"]
            and data["source"]["db"] == "two_clocks"
            and key["payload"]["version_id"] == data["after"]["version_id"],
            "Primul eveniment de contract nu confirmă snapshotul")
    print(f"PASS SNAPSHOT | {PREFIX}contract_version | offset={offset} | op=r | "
          f"snapshot={data['source']['snapshot']} | tx_to={data['after']['tx_to']}")
