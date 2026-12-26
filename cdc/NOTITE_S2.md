# Two Clocks CDC · Rezultatele de pe al doilea laptop

Nume și prenume __________________________   Data _____________

Sistem de operare, versiuni Docker și Compose __________________________

## Demonstrația împreună cu S1

- Numele jurnalului și data rulării
- Cele trei răspunsuri din fiecare bază
- Un eveniment Kafka identificat prin cheie. Ce valori se schimbă între `before` și `after`?

## Replica PostgreSQL

- Ce am verificat sau modificat personal în schemă, conector și verificator
- Câte rânduri am obținut în fiecare bază la T01 și T38
- Rezultatele Q0, Q6 și verificării orfanilor
- Numărul de probe, mediana și maximul latenței în ms
- De ce sunt evitate cheile străine pe replică și cum se verifică relațiile
- Ce decizie din configurarea sursei voi explica în filmare

## Testele de avarie

Completează predicția înainte de fiecare test. Folosește ore UTC și citează liniile relevante din jurnal.

| Test | Predicție | Oră, stare task și log | Observație și remediu | Explicația rezultatului |
|---|---|---|---|---|
| 4. PostgreSQL oprit | | | Timp până la verificarea integrală ___ s | |
| 5. Buget respins | | | Efect asupra contractului valid ___ | |
| 6. Repornire JDBC | | | Chei distincte ___, inserări ___, actualizări observate ___ | |

## Probleme și contribuții

- Ce nu a funcționat, mesajul exact, modificarea și rezultatul retestării
- Fișiere modificate și motiv
- Corecturi propuse pentru raport
- Ce mai trebuie verificat împreună cu Victor
