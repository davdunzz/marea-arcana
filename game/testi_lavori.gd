extends RefCounted
## Le parole dei lavori: gli avvisi delle bacheche, chi riceve il pacco, chi si nasconde, chi ringrazia.
const NOMI := {"pacco": "Un pacco da consegnare", "lumi": "Lampioni addormentati", "bestia": "Una bestia a spasso", "orto": "Verdure cercasi", "erbe": "Cercasi erbe", "botti": "Botti stregate", "tetti": "Il giro dei tetti", "nascondino": "Nascondino"}
const AVVISI := {
	"pacco": ["Pacco da portare a casa di %s. È fragile. È anche in ritardo.", "Per %s: consegnare di corsa, bussare forte, non aprire. Dentro si muove.", "Cercasi gambe veloci. Le mie sono finite. Il pacco è per %s."],
	"lumi": ["I lampioni del quartiere si sono addormentati tutti insieme. Vanno accesi in fila, svelti, prima che si riaddormentino.", "Il lampionaio ha il raffreddore e starnutendo ha spento mezza via. Si cerca qualcuno col fuoco facile."],
	"bestia": ["Se n'è andata di nuovo. %s, buon carattere, pessimo senso dell'orientamento. Riportarla qui, con le buone.", "Smarrita: %s. Segni particolari: mastica. Chi la trova la accarezzi: poi viene da sola."],
	"orto": ["Stasera zuppa per tutto il vicolo e in dispensa c'è solo l'eco. Servono sei %s. Non chiediamo da dove arrivano.", "Gara di torte. Servono sei %s, belle. Il mio orto partecipa alla protesta."],
	"erbe": ["Il dottore è a letto e la medicina non si fa da sola. Servono tre di: %s. Fresche, e possibilmente zitte.", "Tisana per tutto il paese, stasera. Mancano tre di: %s. E qualcuno che assaggi per primo."],
	"botti": ["Dieci fra botti e casse si sono messe a borbottare di notte. Sono stregate. Sfasciarle, per favore, prima che imparino a cantare.", "Partita di botti difettosa: ridono. Chi le rompe tutte in fretta fa un favore al sonno del paese."],
	"tetti": ["Sfida! Il giro dei tetti, in scopa, dieci cerchi. Il campione in carica è un piccione.", "Dicono che fra questi camini non si può volare. Lo dicono quelli senza scopa."],
	"nascondino": ["Giochiamo a nascondino. Siamo in quattro. Conta fino a dieci e non guardare. HAI GUARDATO.", "I bambini si sono nascosti così bene che le mamme cominciano a preoccuparsi. Ritrovarli tutti prima di cena."]}
const GENTE := ["Donna Ersilia", "Mastro Gelindo", "la vedova Papavero", "il signor Quinto", "zia Ombretta", "Gaspare il lungo", "Gaspare il corto", "la sarta Isolina", "nonno Attilio", "Pia dei gerani", "il notaio Bruma", "Rosa la sorda"]
const BESTIE := {"cane": "un cane", "asino": "un asino", "mucca": "una mucca", "cavallo": "un cavallo"}
const VERDURE := {"zucca": "zucche", "cavolo": "cavoli", "mais": "pannocchie"}
const VIA := {"pacco": "Consegna il pacco a %s, prima che scada il tempo", "lumi": "Accendi tutti i lampioni spenti, prima che si riaddormentino", "bestia": "Trova %s, accarezza la bestia e riportala alla bacheca", "orto": "Porta alla bacheca sei %s", "erbe": "Porta alla bacheca tre di: %s. La bussola ti accompagna", "botti": "Rompi tutte le botti stregate", "tetti": "Vola attraverso i cerchi", "nascondino": "Trova i quattro bambini"}
const GRAZIE := {      # da dietro la porta, quando arriva il pacco
	"paesano1": "Il mio pacco! Ed è tutto intero! …Be', quasi tutto.", "paesano2": "Di già? L'altro corriere ci metteva una settimana e due scuse.", "paesano3": "Mettilo lì. No, più in là. No, com'era prima. Perfetto.",
	"paesana1": "Che gambe! Se avessi vent'anni di meno ti farei portare anche il divano.", "paesana2": "Grazie! È il regalo per mio marito. Tu non hai visto niente.", "paesana3": "Finalmente! Se si muove, è normale. Se smette, dimmelo.",
	"contadino": "Oh, i semi! Li pianto stasera. Domani avrò un albero, o un problema.", "contadina": "Benedetto chi corre. Tieni, e comprati qualcosa di caldo."}
const TARDI := {"pacco": "Fuori tempo. Il pacco è tornato indietro da solo, offeso. Se vuoi, riproviamo.", "lumi": "Si sono riaddormentati tutti. I lampioni, qui, sono fatti così: o tutti o nessuno.", "botti": "Tempo scaduto. Le botti superstiti stanno brindando.", "nascondino": "È ora di cena: sono usciti da soli. Hanno vinto loro, e non smetteranno di dirlo.", "tetti": "Il piccione resta campione. Lo si sente ridere fin quaggiù."}
const BIMBI_RIDE := ["Hihihi!", "Ssh! Arriva!", "Non guardare qui!", "Non ci sono!"]
const BIMBI_PRESO := ["Uffa! Mi hai visto!", "Non vale! Hai la magia!", "Trovato! Adesso tocca a te!", "Come hai fatto?"]
const FAMA := [[3, "Faccia nota", "Qui ti salutano per primi."], [8, "Di casa", "Le botteghe ti fanno il prezzo buono."], [15, "Di famiglia", "Quando passi, qualcuno mette da parte il pane."], [25, "Cittadinanza onoraria", "C'è una sedia col tuo nome, in taverna. Anche quando è occupata."]]
const SALUTI := ["Con te in giro i pacchi arrivano prima delle scuse. Buona giornata!", "Se cerchi lavoro, la bacheca è piena. Se cerchi pane, oggi offro io.", "Con te in giro, i lampioni si accendono per educazione.", "Guardate chi c'è! Il nome più bello del paese. E non lo dico solo io."]
const ASSALTO := ["La campana! Non sono le ore: è un allarme. Qualcosa sta arrivando dalla strada.", "Sono finiti. Il paese riapre le finestre, una alla volta, come occhi."]
const ASSALTO_GENTE := ["Tutti dentro! Tutti dentro!", "Arrivano i Silenti! Chiudete tutto!", "Ci serve magia! Da questa parte!"]
