# Two Clocks CDC · Fișa de lucru pentru studentul 2

Tu răspunzi de replica PostgreSQL, de verificarea datelor și de ultimele trei experimente de avarie. Există deja o implementare verificată pe primul laptop. Pe laptopul tău trebuie să o reproduci, să verifici deciziile tehnice și să documentezi rezultatele proprii.

## 1. Pregătește laptopul

Ai nevoie de Docker Engine 24+ cu Compose sau Docker Desktop, Bash, Make, curl, Python 3.9+, `timeout`, acces la internet și aproximativ 6 GB RAM disponibili. Pe Windows folosește WSL 2 cu integrarea Docker activă. Păstrează folderul în sistemul de fișiere Linux. Bazele de date, Kafka, Connect și driverele de verificare rulează în containere.

Într-un terminal Linux sau WSL 2 clonează depozitul și intră în folderul de lucru.

```bash
git clone https://github.com/Rotciv004/two-clocks.git
cd two-clocks/cdc
```

Dacă ai descărcat arhiva ZIP de pe GitHub, extrage-o și deschide un terminal în `two-clocks-main/cdc`. Rulează toate comenzile de mai jos din folderul cu `ruleaza.sh`. Asigură-te că porturile locale 8083 și 18083 sunt libere. Conturile din configurație sunt doar pentru containerele laboratorului local.

La prima rulare, scriptul copiază [fișa de observații](NOTITE_S2.md) în `Rezultate_S2/NOTITE_S2.md`. Completează copia din acest folder. Git ignoră folderul, iar scriptul păstrează notițele între rulări. Păstrează jurnalele și în caz de eroare.

## 2. Începe cu demonstrația împreună cu Victor

```bash
bash ruleaza.sh demo
```

Exemplul profesorului folosește MySQL și PostgreSQL. Verifică `RUNNING` pentru ambele taskuri, rezultatul Rusu / Pop / Rusu, `ALL TABLES MATCH` și evenimentele Kafka de la final. Alege un eveniment `op=u` și identifică valorile `before`, `after` și `source.ts_ms`. Jurnalul integral se salvează în `Rezultate_S2/`.

## 3. Verifică implementarea Two Clocks

Citește înainte de rulare fișierele `WORKPLAN.pdf` și `INSTRUCTIONS.pdf` de pe Teams. În [proiect](Two_Clocks_CDC/) urmărește ce se întâmplă cu o versiune de contract din MariaDB până în PostgreSQL.

| Fișier | Ce verifici și explici |
|---|---|
| [10_target_schema.sql](Two_Clocks_CDC/db/postgres/init/10_target_schema.sql) | De ce cheile vin din sursă, cum se păstrează microsecundele și sumele exacte și de ce lipsesc cheile străine la destinație. |
| [11_views.sql](Two_Clocks_CDC/db/postgres/init/11_views.sql) | Ce detectează Q0 și cum se selectează versiunile la un VT și un TT date. |
| [sink.json](Two_Clocks_CDC/connectors/sink.json) | Cum ajunge `a1.two_clocks.contract_version` în `public.contract_version` și ce efect au `record_key`, `upsert` și `delete.enabled`. |
| [verify.py](Two_Clocks_CDC/scripts/verify.py) și [checks](Two_Clocks_CDC/scripts/checks/) | Cum sunt comparate rândurile și cheile și cum se calculează latența reală. |

Din același folder cu `ruleaza.sh` rulează comanda următoare.

```bash
bash ruleaza.sh proiect
```

La prima rulare se verifică schema inițială, înregistrarea ambilor conectori, snapshotul, redarea T02-T38, integritatea, latența și cele două interogări Q6. Compară jurnalul propriu cu reperele de mai jos.

| Verificare | Rezultat așteptat |
|---|---|
| T01 | 218 rânduri în fiecare bază, 73 de versiuni |
| T38 | 374 de rânduri în fiecare bază, 131 de versiuni, 38 de tranzacții |
| Integritate | `PASS Q0`, `PASS ORPHANS` pentru 11 relații, `lag=0` |
| Q6 pentru CL01 la 2 martie | H01 / H02 / H01 în fiecare bază, pe 5, 12 și 16 martie |
| Latență | 20 de probe. Notează mediana și maximul măsurate pe laptopul tău, în ms. |
| Final | `PASS PASUL 4` și `PASS S2` |

După succes, scriptul oprește serviciile și păstrează volumele proprii pentru reluare. Într-o a doua rulare la T38, redarea și măsurarea deja încheiate sunt omise. Păstrează primul jurnal. Dacă o verificare eșuează, trimite jurnalul și discută cauza cu Victor înainte de resetare.

## 4. Execută și interpretează testele 4, 5 și 6

**Înaintea fiecărei comenzi**, completează predicția în `Rezultate_S2/NOTITE_S2.md`. Rulează testele pe rând. Coordonează-te cu Victor pentru partea de scrieri pe MariaDB. În aceste teste, scriptul execută scrierile prin API-ul A1.

```bash
bash ruleaza.sh 4
bash ruleaza.sh 5
bash ruleaza.sh 6
```

- **Testul 4.** Oprește PostgreSQL în copia de test. Identifică starea taskului JDBC și timpul de la pornirea PostgreSQL până la prima verificare integrală reușită.
- **Testul 5.** Urmărește eroarea constrângerii de buget, efectul asupra unui contract valid și recuperarea ambelor scrieri.
- **Testul 6.** Verifică dacă repornirea JDBC în timpul scrierilor a dus la reaplicări. Compară cheile, istoricul și suma de control. Precizează ce ai observat efectiv.

Fiecare test folosește un proiect temporar separat și îi elimină volumele la final. Un task poate ajunge în `FAILED` în timpul incidentului. Verifică verdictul final `PASS 5.4`, `PASS 5.5` sau `PASS 5.6` și `PASS S2`. La probleme consultă `TROUBLESHOOTING.pdf` de pe Teams.

## 5. Trimite rezultatele lui Victor

Trimite **folderul `Rezultate_S2/` cu cele cinci jurnale și fișa `NOTITE_S2.md` completată**, inclusiv erorile reale și eventualele modificări necesare. Dacă ai schimbat codul, trimite și fișierele modificate cu explicația fiecărei schimbări. Nu include volume, dumpuri sau parole personale.

[Raportul](Two_Clocks_CDC/REPORT.pdf) este copia de lucru de pe primul laptop. Revizuiește paginile 3-6 și 8. Confirmați împreună contribuțiile și inițialele pe o singură versiune a raportului. Pentru filmare, prezintă destinația, compară Q6 în cele două baze și explică o decizie din partea lui Victor, de exemplu rolul setărilor `ROW` și `FULL` în jurnalul binar. Filmarea finală se face împreună, de la zero, în maximum 10 minute.

Acest folder este pentru colaborare. Pentru predarea pe Teams folosiți separat structura din pasul 6 al instrucțiunilor.
