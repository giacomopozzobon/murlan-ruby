# Murlan

Il gioco di carte Murlan da terminale: tu contro 1–3 CPU esperte, una mano alla volta.
Scritto in Ruby, senza gemme esterne.

## Requisiti

- Ruby (la versione è in [`.ruby-version`](.ruby-version))
- Nient'altro: i test usano Minitest, che è nella libreria standard

## Avvio

```sh
bin/murlan
```

Ti chiede il nome e il numero di giocatori (da 2 a 4). Poi si gioca a turni.

## Come si gioca

Lo scopo è restare senza carte in mano. Il primo a finire le carte arriva primo, l'ultimo a restare con carte arriva ultimo.

- La prima giocata deve includere il **3♠**.
- Si gioca una singola, una coppia, un tris, una scala (5 o più carte consecutive) oppure una bomba (4 carte uguali) o una scala colore.
- Ogni giocata deve battere quella sul tavolo, oppure puoi passare.

Le regole complete sono in [`murlan-rules.md`](murlan-rules.md).

## Comandi

Durante il tuo turno digita:

| Comando | Effetto |
| --- | --- |
| `1 4 7` | gioca le carte in posizione 1, 4 e 7 |
| `passa` | passa il turno (non si può se il tavolo è vuoto) |
| `s` | suggerimento della CPU per la mossa migliore |
| `storia` | storico delle mosse della mano |
| `aiuto` | elenco dei comandi |
| `esci` | interrompe la partita |

## Esempio di partita

Il tavolo mostra le tue carte numerate (le posizioni servono per giocare), le CPU e le ultime mosse:

```
┌────────────────────────────────────────────────────────────────────┐
│      CPU 1                                             CPU 2       │
│   ▪▪▪▪▪▪▪▪▪▪…            · tavolo vuoto ·           ▪▪▪▪▪▪▪▪▪▪…    │
│     18 carte            gioca liberamente             18 carte     │
│                             Giacomo ◀                              │
│                              18 carte                              │
│             1:[3♦] 2:[3♠] 3:[5♦] 4:[6♠] 5:[7♣] 6:[7♦]              │
│           7:[7♥] 8:[8♣] 9:[8♦] 10:[8♠] 11:[10♥] 12:[J♥]            │
│          13:[K♦] 14:[A♣] 15:[A♥] 16:[A♠] 17:[2♠] 18:[JN]           │
└────────────────────────────────────────────────────────────────────┘

  Turno: Giacomo   ·   1 4 7 · passa · suggerimento · storia · aiuto · esci
  › 3 giocatori. Inizia Giacomo. La prima giocata deve includere il 3♠. Digita 'aiuto' per i comandi.
```

Una sequenza di turni (con il suggerimento e una mossa rifiutata):

```
  › CPU 1 gioca tris: 3♣ 3♥ 3♠.
  Turno: Giacomo   ·   1 4 7 · passa · suggerimento · storia · aiuto · esci
  › Consiglio: gioca tris — J♣ J♦ J♠ (digita 16 17 18)
  Turno: Giacomo   ·   1 4 7 · passa · suggerimento · storia · aiuto · esci
  › Questa combinazione non può battere quella sul tavolo.
Giacomo> Partita interrotta.
```

## Test

```sh
bin/test
```

Esegue tutta la suite (Minitest). Circa 3 secondi: la parte più lunga sono le partite complete giocate solo dalle CPU, che verificano che ogni mano finisca, con tutte le carte conservate e solo mosse legali.

## Struttura

```
bin/murlan              avvio della CLI
bin/test                esecuzione dei test
lib/murlan/game.rb      una mano: turni, giri, passaggi, classifica
lib/murlan/combination.rb   riconoscimento e confronto delle combinazioni
lib/murlan/move_generator.rb  generazione delle giocate legali
lib/murlan/strategy.rb  euristiche della CPU
lib/murlan/cpu.rb       sceglie la mossa della CPU
lib/murlan/cli.rb       interfaccia a riga di comando
test/                   test (Minitest)
```
