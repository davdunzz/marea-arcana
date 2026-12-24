# Marea Arcana

Gioco 3D open world in prima persona per Windows: mare, isole e magia.
Ti svegli su uno scoglio senza ricordi. Un diario con le pagine strappate dice che sei un mago. Ogni pagina che ritrovi è un incantesimo; quando le avrai rimesse insieme costruirai una barca e salperai per Brumaria, dove Astralba, la scuola di magia, aspetta di sapere il tuo nome.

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
| F | chiamare la cavalla Nuvola |
| J, M, Esc | diario, mappa, pausa |

Funziona anche con un controller.

## Per chi sviluppa

Progetto [Godot 4.7.2](https://godotengine.org), GDScript, senza plugin né DLL.

- `boot/` avvio e aggiornamento automatico (parte prima di ogni patch)
- `game/` il gioco: `gioco.gd` regia e salvataggi, `storia.gd` missioni, `testi.gd` dialoghi, `magia.gd` incantesimi, `mondo.gd` terreno, `mare.gd` onde, `cielo.gd` tempo e luce
- `shaders/`, `assets/`
- `tools/` generatori di mappe, modelli, musica e suoni (leggono i pacchetti originali da cartelle locali, indicate in cima a ogni file); `pubblica.py` crea le versioni
- `test/partita.tscn` bot che gioca la storia: `godot --headless --path . --fixed-fps 60 res://test/partita.tscn -- da=risveglio a=libero`

Crediti e licenze dei materiali in [CREDITS.md](CREDITS.md).
