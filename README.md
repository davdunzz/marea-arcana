# Marea Arcana

Gioco 3D open world in prima persona per Windows: mare, isole e magia.
Ti svegli su uno scoglio senza ricordi. Un diario con le pagine strappate dice che sei un mago. Ogni pagina che ritrovi è un incantesimo; quando le avrai rimesse insieme costruirai una barca e salperai per Brumaria, dove Astralba, la scuola di magia, aspetta di sapere il tuo nome.

**Libro Primo — Il nome nel mare.** Lo Scoglio di Nessuno, la traversata, i tre Sigilli, l'arrivo ad Astralba.
**Libro Secondo — La notte che manca.** La scuola da dentro: lezioni di pozioni, duelli, volo, creature e astronomia, le Case e i loro punti, un bambino di cui nessuno si ricorda più e una scala che non porta da nessuna parte. Chi aveva già finito il Libro Primo riprende da qui.

**Fra un capitolo e l'altro.** Diciotto incarichi nei villaggi (un cane che aspetta sul molo, un mulino in sciopero, un secchio fatto re), la pesca con quattordici specie, le case aperte, le cacce, un bestiario da riempire. Gli incantesimi crescono con l'uso e si combinano fra loro.

## Scarica e gioca

**[Scarica MareaArcana.exe](https://github.com/davdunzz/marea-arcana/releases/latest/download/MareaArcana.exe)** e aprilo. È un file solo, niente da installare.

Alla prima apertura Windows può mostrare «PC protetto da Windows», perché il file non ha una firma a pagamento: clic su **Ulteriori informazioni**, poi **Esegui comunque**.

Serve Windows 10 o 11 a 64 bit con una scheda video che supporti Vulkan 1.2 o DirectX 12. La qualità si adatta da sola e si cambia in *Opzioni*.

## Aggiornamenti

Il gioco si aggiorna da solo: a ogni avvio guarda l'ultima versione pubblicata qui, scarica solo i file cambiati e parte. Senza internet si gioca con la versione che si ha già. I salvataggi restano.

Per pubblicare un aggiornamento basta un push su `main`: GitHub Actions controlla gli script, fa giocare la storia a un bot, crea il file .exe, lo prova su Windows e pubblica la nuova versione. Se un controllo fallisce non esce nulla e chi gioca resta sulla versione precedente.

Il numero di versione è in [`VERSIONE`](VERSIONE); il terzo numero cresce da solo.

## Comandi

| Tasto | Azione |
|---|---|
| W A S D, mouse | muoversi e guardare (in barca: vela e timone) |
| Shift, Spazio | correre, saltare (Spazio tenuto in aria: planare) |
| Clic sinistro, clic destro | lanciare l'incantesimo, scagliare ciò che si solleva |
| 1–9 o rotella | scegliere l'incantesimo |
| E | parlare, raccogliere, salire e scendere |
| Q, R | schivare, bere un infuso |
| F | chiamare la cavalla Nuvola |
| J, M, Esc | diario, mappa (dentro la scuola: la pianta, con un clic si va nelle stanze già viste), pausa |
| P | modalità foto: il tempo si ferma, la camera è libera |

I tasti si cambiano in *Opzioni*. Funziona anche con un controller, menu compresi. Le partite salvate sono tre, indipendenti.

## Per chi sviluppa

Progetto [Godot 4.7.2](https://godotengine.org), GDScript, senza plugin né DLL.

- `boot/` avvio e aggiornamento automatico (parte prima di ogni patch)
- `game/` il gioco: `gioco.gd` regia e salvataggi, `storia.gd` e `storia2.gd` missioni, `testi*.gd` dialoghi, `incarichi.gd` e `testi_inc.gd` incarichi dei villaggi, `scene.gd` e `regia.gd` scene filmate, `arte.gd` livelli, congiunzioni e bestiario, `nemico.gd` e `bestie.gd` creature, `pesca.gd` la pesca, `scuola.gd` gli interni di Astralba, `lezioni.gd` le lezioni, `magia.gd` incantesimi, `mondo.gd` terreno, `mare.gd` onde, `cielo.gd` tempo e luce
- `shaders/`, `assets/`
- `tools/` generatori di mappe, modelli, musica e suoni (leggono i pacchetti originali da cartelle locali, indicate in cima a ogni file); `pubblica.py` crea le versioni
- `tools/scuola.py` modella le stanze della scuola e ne precalcola la luce con Blender Cycles (`pip install bpy`): `python3 tools/scuola.py biblioteca spp=96`
- `test/partita.tscn` bot che gioca la storia: `godot --headless --path . --fixed-fps 60 res://test/partita.tscn -- da=risveglio a=libero`
- `test/incarichi.tscn` bot che finisce tutti gli incarichi e pesca, `test/lotta.tscn` ogni creatura contro ogni incantesimo, `test/fuzz.tscn` azioni a caso

Crediti e licenze dei materiali in [CREDITS.md](CREDITS.md).
