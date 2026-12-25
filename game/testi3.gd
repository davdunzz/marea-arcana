extends RefCounted
## Le parole del Libro Terzo — Le Isole Senza Nome. Come in testi.gd: "testo" parla il personaggio, ["Tu", "testo"] parli tu.

const PONTE := ["Passò un mese. Nevicò, smise, ricominciò.", "La pagina bagnata, intanto, non si asciugava.", "Ogni mattina, sul comodino, c'era una pozzanghera un po' più grande."]
const TRAVERSATA := ["Tre giorni verso sud. Ogni ora il vento scende un poco, come uno che abbassa la voce.", "La quarta notte le stelle stanno sopra la barca e sotto la barca. Non si capisce più quale sia il cielo.", "Poi la carta finisce. E oltre il bordo, piccola, c'è una luce."]
const RITORNO := ["A nord, verso casa. Il vento adesso c'è, e si dà delle arie.", "Dopo tre notti, il profumo del pane di Zita arriva prima del porto."]
const ANDATA := ["Di nuovo a sud, dove le carte finivano.", "Adesso, oltre il bordo, qualcuno ha aggiunto un foglio."]

const DIARIO := {
	"brezza3": "La pagina gocciola ancora. Su di me, per la precisione. Chiediamo alla Capitana Brezza, al molo di Portolume: il sale lo riconosce a naso.",
	"scafo3": "Una barca da mare aperto. Mastro Olmo brontolerà. Se non brontola, preoccupati.",
	"salpa3": "A sud, oltre gli scogli. Le carte finiscono lì. Io, se permetti, sto nella tasca impermeabile.",
	"luce3": "Senti? …Appunto. Niente vento, niente onde, niente gabbiani. C'è una luce sola, laggiù. Andiamo da lei.",
	"marea3": "Qualcuno tiene accesa quella luce. Sali. E sii gentile: ho una strana sensazione, come di averci già litigato.",
	"senzanome": "Parla con la gente del villaggio. Io intanto scrivo tutto: qui mi sa che serve.",
	"olio3": "Si alza la nebbia. E sotto la nebbia si alza qualcos'altro. Al faro. Subito.",
	"tre_isole": "Tre isole, tre nomi. L'ordine lo scegli tu. Io voto per quella dove si nuota di meno.",
	"sirene3": "Le sirene. Ti diranno cose bellissime. È così che le riconosci.",
	"sotto3": "Sott'acqua. Io. Un libro. …Va bene. Però poi mi asciughi TU, pagina per pagina.",
	"bonaccia3": "Il mare si è fermato del tutto, e la vela pende. Hai Ventus, no? Soffiaci dentro.",
	"ultima3": "Questa spiaggia la conosco. Cioè: la conosci tu. Io ho solo i brividi.",
	"muta3": "È grande. È MOLTO grande. Tieni la barca in movimento, e mira a quello che ti guarda.",
	"nome3": "Ferma. Guarda la bocca. Non morde: sta provando a dire qualcosa.",
	"festa3": "Le luci. Guarda le luci."}

const SPRONI := ["La bussola, da queste parti, segna «forse». Segui la linea dorata.", "Con Ventus puoi soffiare nella tua stessa vela. È barare. Approvo.", "Se vedi una bottiglia che galleggia, raccoglila. Ho un sospetto su chi le ha scritte.", "Con M vedi la carta. Dove ci sono le macchie, i nomi li rimettiamo noi.", "Sott'acqua si scende con {scendi} e si risale con {salta}. Io chiudo gli occhi. Non ho gli occhi. Li chiudo lo stesso."]
const LIBERO := ["Le isole adesso hanno un nome. Una l'hai scelto tu. Ogni tanto lo dico ad alta voce, per allenarmi.", "Marea dice che il caffè è pronto. Dice sempre che è pronto. Non dice mai che è buono.", "Ci sono ancora bottiglie, in giro per il mare. Le riconosco dalla calligrafia.", "Dondola si è spostata di due metri. Per lei è una vacanza.", "Da nord si torna a Brumaria, da sud alle isole. Una rotta è solo una strada che si asciuga subito."]

# ---------- Atto primo: verso sud
const BREZZA_3 := [
	"Fammi annusare.",
	"…Sale vecchio. Sale di sud. Di dove le carte finiscono e il cartografo ha scritto «boh».",
	["Tu", "Le Isole Senza Nome."],
	"Quando facevo il mozzo, un nome ce l'avevano. Una per una. Ci portavo il pane e le lettere.",
	"Poi, sette anni fa, apro la carta e al posto dei nomi ci sono delle macchie. Da quel giorno, laggiù, non tira più un filo di vento.",
	["Tu", "Sette anni."],
	"Già. Lo stesso numero che ti porti in tasca tu. Io ai numeri non credo. Al mare sì.",
	"Con quel guscio non ci arrivi. Vai da Mastro Olmo, in piazza: digli che ti serve una barca da mare aperto.",
	"E digli che offri tu. Così si ricorda di essere generoso."]
const BREZZA := ["Un mare che non si muove non è un mare. È una domanda.", "A sud, oltre gli scogli. Quando la carta finisce, tu continua.", "Se trovi il mio berretto, laggiù, è rosso. L'ho perso a dodici anni. Ci tengo ancora."]
const OLMO_3 := [
	"Prima una bacchetta. Adesso una barca. L'anno prossimo che cosa vuoi, una cattedrale?",
	["Tu", "Mi manda la Capitana Brezza."],
	"Lo so. È passata ieri a dirmi che oggi saresti venuto. Quella donna sente il vento prima che il vento si decida.",
	"Lo scafo l'ho già rinforzato, stanotte. Non ringraziarmi: quando non dormo, pianto chiodi.",
	"Manca la polena. È la faccia della barca. Il mare, prima di decidere, guarda quella."]
const POLENE := [["La volpe: piccola e svelta", "La volpe. Andrai più veloce. E ruberà qualcosa a qualcuno, prima o poi.", "Polena della volpe — la barca è più veloce"], ["La dragonessa: non affonda per principio", "La dragonessa. Ci vuole ben altro che un'onda, per quella lì. Purtroppo, in mare, il ben altro c'è.", "Polena della dragonessa — lo scafo regge di più"], ["La civetta: vede al buio", "La civetta. Con lei davanti la magia ti torna prima. Non so perché. L'ho intagliata di martedì.", "Polena della civetta — in barca il mana torna prima"]]
const OLMO_4 := [
	"E questa è una lanterna di prua. Olio di Fangombra: resta accesa anche sott'acqua. Non chiedermi come l'ho provata.",
	"Ehi. Torna. Ho finito il legno buono per quelli che non tornano."]
const OLMO := ["La barca è al molo. Trattala bene: ha passato la notte in bianco anche lei.", "Una polena non porta fortuna. Porta coraggio. È più pesante, ma dura di più."]
const NICO_C := [["Nico (conchiglia)", "Pronto? Si dice pronto, a una conchiglia? Com'è il mare? È vero che è bagnato?"], ["Viola (conchiglia)", "Ridammela. …Ciao. Noi siamo in biblioteca. Quinto dice che le tue isole mancano da tutti gli atlanti. Al loro posto c'è un segno, come quando si toglie un quadro."], ["Tu", "Le rimettiamo al loro posto."], ["Nico (conchiglia)", "SE TI SERVE AIUTO IO GRIDO DALLA TORRE. Ho una voce che…"], ["Viola (conchiglia)", "Lo sappiamo, Nico."]]

# ---------- Atto secondo: il capo e il faro
const MAREA_1 := [
	"Ciao, Nessuno.",
	["Tu", "…Come mi hai chiamato?"],
	"Nessuno. Era una battuta. Ti ho tirato fuori dal mare con la canna da pesca, sette anni fa. «E tu chi sei?» ti ho chiesto. E tu, sputando acqua: «Nessuno». Ti è rimasto addosso.",
	["Tu", "Sette anni fa. Dopo la torre."],
	"Dicevi di essere caduto da una torre. Qui torri non ce ne sono. Ho pensato: o è matto, o è un mago. Poi hai starnutito e mi è volato via il tetto.",
	["Tu", "Io… ho vissuto qui?"],
	"Non qui. Laggiù, dove adesso c'è la nebbia: l'ultima isola. Ti sei fatto una capanna storta e hai detto che era dritta. Sette anni di caffè, di domande e di calzini stesi sul mio faro.",
	"…Non ti ricordi niente.",
	["Tu", "No. Mi dispiace."],
	"Ah.",
	"Be'. Io credevo che non fossi più tornato perché sei maleducato. Così è peggio. Però è anche meglio.",
	["Tu", "Perché sono andato via?"],
	"Perché il mare si è ammalato. Prima ha perso il vento. Poi ha cominciato a prendersi i nomi. Delle isole, all'inizio.",
	"Tu te n'eri accorto prima di tutti: li scrivevi in un libro, ogni sera. Poi una notte sei partito, da solo, in mezzo a una tempesta, su una barca che non avrei prestato a un gatto.",
	"Ti ho urlato dietro dalla scogliera finché non ho perso la voce. E io, la voce, non la perdo mai.",
	["Tu", "Eri tu. Nella tempesta."],
	"Certo che ero io. Urlavo «TORNA INDIETRO, SCEMO». A te che cosa è arrivato?",
	["Tu", "Una voce che mi chiamava."],
	"Ecco. Il succo era quello.",
	"Adesso scendi al villaggio, e parla con la gente. Guardali bene. Poi torna su, prima che faccia buio."]
const MAREA_PRIMA := ["Sono la guardiana del faro. L'ultima. Gli altri fari hanno smesso di rispondere.", "Il caffè è pronto. Non ho detto che è buono.", "La luce la vedono tutti. È chi la tiene accesa, che non si vede mai."]
const PESCATORE_1 := [
	"Buongiorno! Piacere. Io sono…",
	"…",
	"Ce l'ho sulla punta della lingua. È che ho una lingua lunga.",
	["Tu", "Non si ricorda come si chiama?"],
	"Fino a domenica lo sapevo. Adesso mia moglie mi chiama «Tu». Io chiamo lei «Cara», che funziona sempre. Al cane, non sapendo che dire, fischio.",
	"La cosa brutta non è non saperlo. È che la mattina, per un momento, non mi manca."]
const VECCHIO_1 := [
	"Qui nascevano i venti, ragazzo. Tutti e otto. Adesso non nasce neanche uno sbadiglio.",
	["Tu", "Come si chiama quest'isola?"],
	"Come si… Ha un nome bellissimo. Comincia con la bocca aperta. «Aaa…»",
	"…No. È scappato. Era qui, l'ho visto. Se n'è andato verso il mare anche lui.",
	"Tu che scrivi: scrivi che c'era. Che un nome c'era."]
const BIMBA_1 := [
	"Io il mio me lo ricordo! Perché sono furba.",
	"Me lo scrivo sulla mano tutte le mattine, con l'inchiostro di seppia. Guarda!",
	["Tu", "…"],
	"…",
	"Stamattina c'era.",
	["Tu", "Vuoi che te ne presti uno, finché non lo ritroviamo?"]]
const PRESTITI := ["Pulce", "Conchiglia", "Capitano"]
const BIMBA_2 := ["%s. …%s! Mi piace. Lo dico piano, così non lo sente l'acqua.", "Però è un prestito, eh? Poi te lo ridò."]
const PESCATORE := ["Ho chiesto al cane se si ricorda il mio nome. Ha abbaiato. Non mi convince: ne ha due sillabe in più.", "Una volta, qui, per dire «vento» c'erano undici parole. Adesso non ne serve nessuna."]
const VECCHIO := ["Aaa… No. Niente. Riprovo dopo cena.", "Il silenzio del mare non è come quello di una stanza. In una stanza, almeno, sai che qualcuno è uscito."]
const BIMBA := ["Ho contato le onde. Zero.", "Se trovi il mio nome è corto e luminoso. Mi pare. O era un gatto."]
const OLIO := [["Marea", "Eccoli. Puntuali come le tasse."], ["Marea", "Salgono dal mare ogni notte, verso la luce. Tienili lontani dal faro: io sto finendo l'olio, e se si spegne stavolta non la riaccendo!"]]
const MAREA_2 := [
	"Guarda come va lontano! Da quando sei partito non la vedevo così. Eri comodo: dicevi «Lux», e io mi risparmiavo quaranta scalini con la latta.",
	["Tu", "Quelli che sono saliti dal mare… erano marinai."],
	"Vengono verso la luce perché è l'unica cosa che ricordano: luce vuol dire casa. Solo che, quando arrivano, non sanno più che cosa farsene.",
	"Adesso però guarda là fuori. Si vedono tutte e tre. L'isola tonda, a est: così tonda non è normale. I relitti, a sud-ovest: più navi che scogli. E quella che fuma, laggiù, a sud-est.",
	"Avevano un nome, tutte. Se il mare li risente, detti da qualcuno che ci crede, magari si sveglia.",
	["Tu", "E tu non te li ricordi?"],
	"Io mi ricordo soltanto il mio. Marea. Me lo dico allo specchio tutte le mattine, forte. I vicini si lamentano.",
	["Tu", "Perché il tuo ti è rimasto?"],
	"…Bella domanda. Se trovi la risposta, portamela insieme ai nomi."]
const MAREA := ["Tre isole. Ti ho lasciato la luce accesa: vedi di usarla.", "Quando ragioni fai una faccia. La facevi anche prima.", "Sul mio faro c'era sempre un tuo calzino. Uno. Mai capito l'altro."]

# ---------- Atto terzo: tre isole, tre nomi (stesso formato degli incarichi)
const ISOLE := {
"dondola": {"nome": "L'isola tonda", "titolo": ["Dondola", "L'isola che dormiva"], "col": "8fe08a",
	"passi": [
		{"t": "Naviga fino all'isola tonda, a est", "k": "vai", "p": ["tartaruga", 0, 0], "r": 330, "det": "Un'isola perfettamente tonda. Con le scaglie. Non dico niente. Dico solo: scaglie."},
		{"t": "Soffia via il muschio dalle pietre con Ventus", "k": "magia", "s": "ventus", "r": 2.6, "fai": "muschio", "pp": [["@pietra0", 0, 1.6, 0], ["@pietra1", 0, 1.6, 0], ["@pietra2", 0, 1.6, 0]], "det": ["«Dondola, dondola, isola mia…»", "«…l'onda ti culla, la notte va via…»", "«…Dormi tranquilla, che fretta non ha: chi sa il tuo nome ti risveglierà.»"]},
		{"t": "Sali in cima all'isola e canta la ninna nanna", "k": "usa", "p": ["@cerchio3", 0, 0.4, 0], "et": "Canta la ninna nanna", "r": 3.6, "fai": "sveglia", "d": [["Tu", "(Canti. Piano. Male.)"], ["Diario", "Perché stai cantando a un'isola?"], ["Tu", "C'era scritto."], ["Diario", "Ha senso. No. Non ha senso. Perché si muove il pavimento?"]]}]},
"promessa": {"nome": "Il cimitero delle navi", "titolo": ["Cala Promessa", "Da qui si partiva giurando di tornare"], "col": "7fb8ff",
	"passi": [
		{"t": "Naviga fino al cimitero delle navi, a sud-ovest", "k": "vai", "p": ["relitto", 0, 0], "r": 210, "det": "Quante navi. Nessuna ha buttato l'ancora: si sono solo… fermate."},
		{"t": "Gli annegati non riconoscono più nessuno", "k": "caccia", "p": ["relitto", 0, 6], "chi": [["affogato", 1.0], ["affogato", 1.0], ["affogato", 1.0], ["affogato", 1.25, "Il Nostromo"]]},
		{"t": "Leggi il giornale di bordo, sul relitto", "k": "usa", "m": "oggetti/libro", "p": ["@giornale", 0, 0, 0], "et": "Leggi il giornale di bordo", "s": 1.2, "d": [["Tu", "«Veliero Promessa. Giorno quaranta senza vento. Il comandante dice che domani torna.»"], ["Tu", "«Giorno quarantuno. Il comandante dice che domani torna.»"], ["Tu", "«Il comandante lo dice ancora. Nessuno ha cuore di chiedergli quale domani.»"], ["Una voce", "Quel giornale è riservato all'equipaggio."]]},
		{"t": "Parla con il comandante", "k": "parla", "id": "ostro", "d": ["Comandante Ostro. Si sale a dritta e si saluta a sinistra.", ["Tu", "Comandante… la nave è spezzata in due."], "Un dettaglio. La rimettiamo a posto domani, col vento.", ["Tu", "Il giornale finisce sette anni fa."], "…", "Dicevo «domani» per tenerli su. L'ho detto così bene che ci hanno creduto anche da morti.", "Adesso non trovano la strada. Vedono una luce, vanno al faro, e il faro non è casa loro.", "Quando un marinaio finisce, gli si mette una lanterna sull'acqua. Una a testa. Io non ho potuto: non ho più le mani asciutte.", ["Tu", "Ci penso io."]]},
		{"t": "Accendi con Ignis le lanterne sull'acqua", "k": "magia", "s": "ignis", "r": 1.6, "fai": "lumini", "pp": [["@lume0", 0, 0.5, 0], ["@lume1", 0, 0.5, 0], ["@lume2", 0, 0.5, 0], ["@lume3", 0, 0.5, 0], ["@lume4", 0, 0.5, 0]], "det": ["Nostromo Vanni. Fischiava sempre la stessa canzone. Nessuno sa quale.", "Lillo, mozzo. Quindici anni. Diceva ventuno.", "Pepe, il cuoco. Il caffè lo bruciava apposta: «almeno è caldo».", "Tina e Tea, gemelle. Una lanterna sola: «dividiamo tutto».", "Quarantuno nomi, letti uno per uno. Guarda come vanno in fila."]},
		{"t": "Torna dal comandante", "k": "parla", "id": "ostro", "d": ["Guarda che fila ordinata. L'ho addestrata io.", ["Tu", "Manca la sua lanterna, comandante."], "Un comandante scende per ultimo.", "Questa cala un nome ce l'ha. Chi salpava da qui si girava verso il molo, e giurava di tornare. Cala Promessa. Scrivilo grande.", ["Tu", "Cala Promessa."], "Senti come suona ancora.", "Allora prometto una cosa anch'io. Quando ti servirà una nave, ne avrai una. Un po' umida."]}]},
"vetriola": {"nome": "L'isola che fuma", "titolo": ["Vetriola", "Dove la sabbia impara a cantare"], "col": "ffb060",
	"passi": [
		{"t": "Naviga fino all'isola che fuma, a sud-est", "k": "vai", "p": ["fornace", 0, 0], "r": 260, "det": "Sabbia nera, fumo, e qualcuno che impreca. Direi che è abitata."},
		{"t": "Parla con la vetraia", "k": "parla", "id": "ampolla", "d": ["NON TOCCARE NIENTE.", "Ah, no. Tocca pure. Non c'è più niente da rompere.", ["Tu", "Lei fa il vetro?"], "Mastra Ampolla. Vetri, lenti, campane e, in un brutto periodo, gnomi da giardino.", "La lente del faro è mia. L'ho soffiata a vent'anni, con mia madre accanto che gridava «PIANO!».", "Poi il vulcano si è addormentato a metà di uno sbadiglio. Niente fuoco, niente vetro. Niente vetro, niente Ampolla.", ["Tu", "Mi serve qualcosa per vedere attraverso la nebbia."], "Una lente di Vetriola. …Aspetta. Come l'ho chiamata? L'avevo in bocca. È già andata.", "Tre sacchi di sabbia nera, dalla spiaggia. E poi qualcuno di svelto che salga fin lassù a svegliarlo."]},
		{"t": "Raccogli la sabbia nera sulla spiaggia", "k": "raccogli", "pp": [{"m": "oggetti/sacco", "p": ["sabbia", -14, 6], "et": "Riempi il sacco"}, {"m": "oggetti/sacco", "p": ["sabbia", 16, -8], "et": "Riempi il sacco"}, {"m": "oggetti/sacco", "p": ["sabbia", 40, 12], "et": "Riempi il sacco"}]},
		{"t": "Sali al cratere: spegni le bocche di fuoco con Gelum", "k": "magia", "s": "gelum", "r": 2.6, "fai": "bocche", "pp": [["@bocca0", 0, 1.2, 0], ["@bocca1", 0, 1.2, 0], ["@bocca2", 0, 1.2, 0]], "det": ["Una in meno. Le altre due ci hanno visti.", "Fischia come una teiera. Una teiera arrabbiata.", "Strada libera. Tiepida, ma libera."]},
		{"t": "Sveglia il vulcano: Ignis, dritto nel cuore", "k": "magia", "s": "ignis", "r": 5.0, "fai": "cuore", "pp": [["@cuore", 0, 2.0, 0]]},
		{"t": "Torna da Mastra Ampolla", "k": "parla", "id": "ampolla", "d": ["L'HAI SVEGLIATO! Senti che caldo! Senti che PUZZA!", "Svelto. Il vetro non aspetta. Io tengo la canna, tu fai il resto. Quando grido, lancia quello che grido.", "FUOCO è Ignis. SOFFIA è Ventus. FREDDO è Gelum. E se sbagli, giuro che lo dico a mia madre."]},
		{"t": "Lancia quello che grida Mastra Ampolla", "k": "magia", "s": "ventus", "r": 2.0, "fai": "vetro", "pp": [["@bolla", 0, 0, 0]]},
		{"t": "Prendi la lente", "k": "parla", "id": "ampolla", "d": ["…Perfetta. Nemmeno una bolla. Cioè: una. Ma è simpatica.", "Montala a prua. La nebbia, davanti al vetro di qui, si scosta: si vergogna.", "Mia madre diceva che il vetro è sabbia che ha imparato ad ascoltare. E quando batti piano, con l'unghia… senti?", ["Tu", "Sembra che dica qualcosa."], "Dice il suo nome. Ve-tri-o-la.", "VETRIOLA! Ecco come si chiama! Ecco come si chiama questo scoglio puzzolente e meraviglioso!"]}]}}
const TARTARUGA := [
	["Una voce, da sotto", "…Chi…"],
	["Una voce, da sotto", "…è…"],
	["Diario", "Prendi appunti. Finirà la frase domani."],
	["Una voce, da sotto", "…che canta così male?"],
	["Tu", "Scusa."],
	["La tartaruga", "No, no. Continua. Nessuno me la cantava più da… quanto? Un pomeriggio?"],
	["Tu", "Sette anni."],
	["La tartaruga", "Un pomeriggio lungo, allora."],
	["Tu", "L'isola… sei tu."],
	["La tartaruga", "L'isola è la schiena. Davanti ci sono io. Dietro c'è la coda, ma non la vedo da un secolo. Mi dicono che stia bene."],
	["Tu", "Come ti chiami?"],
	["La tartaruga", "…Ce l'avevo. Era dentro una canzone."],
	["Tu", "Dondola."],
	["La tartaruga", "…"],
	["Dondola", "Dondola. Sì. Quella sono io. Che bel rumore fa."],
	["Dondola", "Ragazzo. Quando avrai bisogno, chiamami. Vengo subito."],
	["Diario", "Subito quanto?"],
	["Dondola", "…Tu comincia presto a chiamare."]]
const ISOLA_FATTA := {"dondola": "Un'isola che si sveglia, ci saluta e si riaddormenta. Ho quarantuno pagine di dubbi, ma il nome ce l'ho: Dondola.", "promessa": "Cala Promessa. Quarantuno lanterne in fila, e nessuna che spinge. Il mare, adesso, mi sembra un po' meno vuoto.", "vetriola": "Vetriola. Se batti sulla lente con l'unghia lo dice da sola. Io l'ho già fatto diciannove volte."}
const TRE := [["Marea (dal faro)", "EHIII! MI SENTI?"], ["Diario", "Siamo a due miglia dal faro."], ["Marea (dal faro)", "SI È MOSSA LA BANDIERA! UN PO'! HO DETTO UN PO'!"], ["Tu", "Un filo di vento."], ["Marea (dal faro)", "A SUD C'È LA NEBBIA! E NELLA NEBBIA CI SONO LE SIRENE! NON CANTANO CANZONI, CANTANO TE! TI DICONO QUELLO CHE HAI SEMPRE VOLUTO SENTIRTI DIRE!"], ["Marea (dal faro)", "TU VAI VERSO QUELLA CHE DICE LA VERITÀ!"], ["Diario", "E come la riconosciamo?"], ["Marea (dal faro)", "È QUELLA CHE DÀ FASTIDIO!"]]
const AMPOLLA := ["Un vetro rotto porta sette anni di guai. Li abbiamo appena finiti.", "Soffiare è facile. È smettere in tempo, il mestiere.", "Gli gnomi da giardino non si discutono. Erano altri tempi."]
const OSTRO := ["Domani c'è vento. Stavolta l'ho sentito davvero.", "Una nave si comanda in piedi. Anche quando non c'è più il ponte.", "Lillo aveva quindici anni. L'ho sempre saputo. Gliel'ho lasciato credere."]
const VETRO := {"ignis": "FUOCO!", "ventus": "SOFFIA!", "gelum": "FREDDO!"}
const VETRO_NO := ["CRAC. Era bellissima. Da capo.", "CRAC. Questa la vendiamo come posacenere. Da capo.", "CRAC. Mia madre lo sa già. Da capo."]
const VETRO_SI := ["Così!", "Bene, bene, bene…", "PIANO! …No, bravo, così.", "Senti come canta!", "Ci siamo quasi!"]

# ---------- Atto quarto: le sirene e la città
const VOCI := [
	[["Hai un calzino spaiato da quattro giorni.", true], ["Vieni, eroe di Brumaria. Qui nessuno ti chiederà più niente.", false], ["È tutto a posto, sai? Puoi dormire. Hai già fatto abbastanza.", false]],
	[["Hai paura. E sei venuto lo stesso.", true], ["Non hai perso niente. Non hai mai perso niente. Resta.", false], ["Non è stata colpa tua. Non è mai, mai colpa tua.", false]],
	[["Laggiù qualcuno ha messo su il caffè per due. È cattivo.", true], ["Sei il mago più grande che sia mai esistito. Lo dicono tutti.", false], ["Vieni: qui si ricordano tutti di te, e nessuno ti fa domande.", false]]]
const VOCI_NO := ["No, no, no! Quella ti faceva i complimenti! Indietro!", "Suonava bene, eh? Appunto. Indietro.", "Se una voce nella nebbia ti dice che sei bravissimo, è una trappola. Te lo dico io che sono la tua autostima."]
const SIRENE_1 := [
	["Una sirena", "Non si è fermato. Con te si fermano sempre tutti, sorella."],
	["Una sirena", "Nessuno segue mai la mia. Dicono che è noiosa."],
	["Tu", "Devo passare."],
	["Una sirena", "Chi passa lascia un nome. È il pedaggio. Noi, di nomi, ci viviamo."]]
const SIRENE_MIO := [["Una sirena", "Quello? Ce l'hai cucito addosso. Te l'hanno ridato in tanti: si vedono i punti. Non si stacca."], ["Tu", "Allora prendete questo: «Nessuno»."]]
const SIRENE_NESSUNO := [["Una sirena", "«Nessuno» non è un nome."], ["Tu", "È stato il mio per sette anni."]]
const SIRENE_2 := [
	["Una sirena", "…È uno scherzo. È un nome fatto di uno scherzo."],
	["Una sirena", "È un nome fatto di qualcuno che rideva. Senti com'è buono. Senti quanto dura."],
	["Una sirena", "Con questo mangiamo fino a primavera."],
	["Una sirena", "In cambio, un respiro. Uno solo, ma grande: ti basta per tutta la città."],
	["Una sirena", "E un consiglio, gratis. Laggiù non cercare tesori. Cerca chi suonava le campane."]]
const CAMPANE := ["«Campana dell'alba. Sveglia i pesci, poi i pescatori, poi i bambini. In quest'ordine.»", "«Campana di mezzogiorno. Si sente fin dentro le pentole.»", "«Campana della sera. Chi suona, chiami. Chi chiama, aspetti la risposta.»"]
const REGISTRO := [
	["Tu", "È il registro della campanara. «ALTOMARE. Città di chi risponde.»"],
	["Diario", "Altomare. Come Aurelio. Come Dora. Venivano da qui."],
	["Tu", "«Ogni sera, all'ultimo rintocco, il mare va chiamato per nome. Se no si sente solo. E un mare che si sente solo è un guaio.»"],
	["Tu", "«Sera di tempesta. L'acqua è già in piazza. Suono lo stesso. La bambina è al sicuro, sulla barca di mio fratello. Adesso salgo e lo chiamo, forte, come si…»"],
	["Tu", "Il resto è acqua."],
	["Diario", "Capisci? Lassù, un uomo rimasto solo ha fatto il Silenzio di terra. Quaggiù, un mare rimasto solo ha fatto il suo."],
	["Tu", "Mangia i nomi degli altri perché sta cercando il proprio."],
	["Diario", "E l'unica che lo sapeva è andata giù con la campana. …Aspetta. Tu li scrivevi tutti, i nomi. In un libro. Nella tua capanna."]]
const ALTOMARE := ["Altomare", "La città di chi risponde"]

# ---------- Atto quinto: l'ultima isola
const BONACCIA := [["Diario", "Si è fermato tutto."], ["Diario", "Anche la goccia che stava cadendo dal remo. Guarda. È lì."], ["Marea (lontana)", "Ehi! …Ehi, tu! Avevo un modo di chiamarti! Com'era?"], ["Tu", "…L'ho dato via."], ["Diario", "Soffia nella vela con Ventus. E se dall'acqua esce qualcosa, non fermarti a fare conoscenza."]]
const CAPANNA := {
	"amaca": ["L'amaca", [["Tu", "Un'amaca con due cuscini. Il secondo è un sacco di farina. Gli ho disegnato una faccia."], ["Diario", "È identico a te. È quasi meglio."]]],
	"tazze": ["Le tazze", [["Tu", "Due tazze. Su una c'è scritto «MIA». Sull'altra: «NON È TUA»."], ["Diario", "La calligrafia è di Marea. Tutt'e due le volte."]]],
	"tacche": ["Le tacche sul muro", [["Tu", "Duemilacinquecentocinquantaquattro tacche. Una al giorno."], ["Tu", "L'ultima è più lunga delle altre. Come se non volessi staccare il coltello."]]],
	"disegno": ["Un disegno", [["Tu", "Una torre, il mare, e un omino che cade. Sotto, con un'altra mano: «Qui sembri una patata»."], ["Diario", "Ha ragione lei. Mi dispiace."]]]}
const LIBRO := [
	["Tu", "Il libro dei nomi. La calligrafia è la mia."],
	["Tu", "«Dondola. Cala Promessa. Vetriola. Altomare. L'ultima isola non ne ha uno: Marea dice che devo darglielo io. Le ho risposto che lo farò il giorno che decido di restare.»"],
	["Tu", "«Anche il mare ha un nome. Stasera ho capito quale. L'ho capito guardando lei che gridava ai gabbiani.»"],
	["Tu", "«Se glielo dico, lo darà via. Lo so com'è fatta. E resterà senza.»"],
	["Tu", "«Parto stanotte. Ad Astralba c'è gente che sa di nomi. Ci sarà un altro modo. Deve esserci un altro modo.»"],
	["Diario", "…Ecco perché eri in mare, quella notte."],
	["Tu", "Il mare si chiama Marea."],
	["Diario", "E Marea, adesso, sta remando verso di noi. Perché sta remando verso di… OH. Non guardare lei. Guarda DIETRO di lei."]]
const MUTA_INIZIO := [["Marea", "NON GUARDARLA NEGLI OCCHI! …No, aspetta, GUARDALA, è lì che devi colpire!"], ["Diario", "In barca! A terra ci schiaccia!"]]
const MUTA_FASI := ["I tentacoli! Finché ne ha, l'occhio resta chiuso!", "L'occhio! È aperto! ADESSO!", "Si è rituffata. Non è finita. Non è MAI finita quando si rituffano."]
const AIUTI := {
	"dondola": [["Dondola", "…Eccomi. Sono in ritardo?"], ["Diario", "Sei PUNTUALISSIMA!"]],
	"promessa": [["Comandante Ostro", "Compagnia, in linea! Avevamo promesso di tornare!"], ["Diario", "La nave! Quella rotta! NAVIGA!"]],
	"cenerina": [["Nico (conchiglia)", "HO GRIDATO! HO GRIDATO FORTISSIMO! È ARRIVATA?"], ["Diario", "È arrivata. È arrivata ECCOME. Giù la testa!"]]}
const MAREA_3 := [
	["Marea", "È finita? L'abbiamo… è morta?"],
	["Tu", "Non è un mostro. È il mare. Ha perso il suo nome, e prova quelli degli altri per vedere se uno gli va bene."],
	["Marea", "E qual è, il suo?"]]
const NOME_DICO := [["Tu", "È il tuo."]]
const NOME_TACCIO := [["Tu", "…"], ["Marea", "Hai la stessa faccia di quella notte. …È il mio, vero?"]]
const MAREA_4 := [
	["Marea", "…"],
	["Marea", "Mia madre suonava la campana, ad Altomare. L'ultima sera ero sulla barca di mio zio, e la sentii gridare dalla torre: «Marea! Marea!». Per tutta la vita ho creduto che chiamasse me."],
	["Tu", "Chiamava tutt'e due."],
	["Marea", "Ecco perché il mio non me l'ha mai portato via. Era già suo. Aspettava che qualcuno glielo restituisse."],
	["Tu", "Se glielo dai, potresti restare senza."],
	["Marea", "E tu saresti partito in mezzo a una tempesta, con quella barca, per non dirmi QUESTO?"],
	["Tu", "…Sì."],
	["Marea", "Sei proprio scemo."],
	["Marea", "Tappati le orecchie. Ho una certa voce."]]
const GRIDO := "MAREAAAAA!"
const NOME_DOPO := [
	["Marea", "…Prova. Come mi chiamo?"],
	["Tu", "Marea."],
	["Marea", "E lei?"],
	["Tu", "Marea."],
	["Marea", "Ah. Allora bastava dirlo in due."],
	["Diario", "Un nome non si consuma. Me lo segno. …L'ho già scritto. Lo riscrivo."],
	["Marea", "Adesso tocca a te. Quest'isola aspetta da sette anni. Come si chiama?"]]
const NOME_ISOLA := "Che nome dai all'ultima isola?"
const NOME_BELLO := [["Marea", "%s."], ["Marea", "…Poteva andare peggio. Per un periodo volevi chiamarla «Isola»."], ["Diario", "%s. Scritto. In inchiostro, stavolta."]]

# ---------- la festa
const FESTA := {
	"isolano1": ["GASPARE! Mi chiamo GASPARE! È un nome orrendo! CHE BELLO!", "Il cane si chiama Ammiraglio. Ecco perché non veniva: lo chiamavo «Bello» e si offendeva."],
	"isolano2": ["Ancora! L'isola si chiama Ancora!", ["Tu", "Àncora, come quella delle navi? O ancóra, come «un'altra volta»?"], "Dipende. Se stai arrivando o se stai partendo."],
	"bimba": ["Mi chiamo Alba! Era corto e luminoso, te l'avevo detto!", "Tieni. Questo era un prestito.", ["Tu", "Puoi tenerlo."], "Due nomi? Si può?", ["Marea", "Qui sì. Abbiamo appena controllato."]],
	"aurelio": ["Senti? È la campana di mezzogiorno. Sono le nove di sera.", "Suonava in ritardo anche quando ero piccolo. Dora ci regolava la colazione.", "Non sapevo che si potesse sentire la mancanza di un ritardo."],
	"tobia": ["Scoglio di Nessuno. L'ho chiamato così vent'anni perché c'era scritto su una bottiglia. Nessuno, qui, Nessuno, là. Non sapevo che eri tu.", "Ho portato il pesce. L'ho pescato io. Era già lì che galleggiava, ma l'ho pescato io."],
	"nico": ["Ho gridato così forte che ad Astralba è cascato un quadro. Era il preside Baldovino. Ha detto che era ora.", "Marea mi insegna a gridare da faro. Dice che ho talento e poca pazienza."],
	"viola": ["In biblioteca, stamattina, gli atlanti si sono riempiti da soli. Quinto ha pianto sottovoce.", "La mia conchiglia adesso prende due stazioni."],
	"brezza": ["Il vento, laggiù, ha un accento buffo. Mi è mancato.", "Il berretto rosso! Ce l'aveva in testa il cane. Trent'anni, e gli sta meglio che a me."],
	"olmo": ["Un graffio. Hai combattuto un mare intero e me la riporti con UN graffio.", "Sono offeso. Pensavo di lavorare tutta la settimana."],
	"eudora": ["Mi avevano detto che eri andato a riportare una pagina.", "La prossima volta, per cortesia, lascia detto quanti mostri ci sono in mezzo."],
	"ampolla": ["Ho rifatto le finestre a tutta l'isola. Gratis. Poi mi pento."],
	"ostro": ["Equipaggio al completo. Domani si salpa sul serio.", "Aspettavo solo il vento, sai? E poi, ragazzo: grazie. Un comandante lo dice una volta sola."]}
const MAREA_5 := [
	"Caffè.",
	["Tu", "…È cattivo."],
	"È sempre stato cattivo! Sette anni a dirmi che era buono! Per educazione!",
	["Tu", "Non ho mai saltato una tazza."],
	"…No. Quello no.",
	"Senti. Io avevo un modo di chiamarti. Faceva ridere. L'hai dato via tu, vero? È tutto il giorno che lo cerco.",
	["Tu", "L'ho lasciato alle sirene, per passare. Mi dispiace. Era il tuo scherzo."],
	"Non importa. Ne ho uno nuovo. L'ho provato allo specchio: funziona.",
	"Ciao, Qualcuno."]
const FINALE := ["Da quella sera, all'ultimo rintocco, qualcuno si affaccia alla scogliera e chiama il mare per nome.", "E il mare, che è educato, risponde: un'onda sola, piano, fino ai gradini.", "Fine del Libro Terzo"]
const FINALE_DIARIO := "Ho finito le pagine. Cioè: ne restano quattro. Le tengo per le emergenze. Tu sei un'emergenza continua."
const MAREA_DOPO := ["Ciao, Qualcuno. Il caffè è pronto. Non ti illudere.", "Ogni sera la chiamo. Ogni sera risponde. Sembriamo due vecchie zie.", "La capanna è ancora storta. Non l'ho raddrizzata. Mi sarei offesa."]
const PESCATORE_DOPO := ["Gaspare! Piacere! …Lo so che ci conosciamo. Mi piace dirlo.", "Undici parole per dire vento. Oggi ne ho usate nove."]
const VECCHIO_DOPO := ["Ancora. Ancora, ancora, ancora. Non mi stanco.", "Stamattina ne sono nati due, di venti. Uno è timido."]
const BIMBA_DOPO := ["Alba la mattina, %s il pomeriggio. Così non si consumano.", "Ho contato le onde. Non ci riesco più. Che bello."]

# ---------- le bottiglie: le ha scritte lui, in sette anni
const BOTTIGLIE := [
	["Giorno 3", "Una signora mi ha pescato. Dice che non mi mangia solo perché non so di niente."],
	["Giorno 40", "Ho costruito una capanna. È dritta. Chi dice il contrario ha la testa storta."],
	["Giorno 112", "Marea mi insegna a pescare. Cioè: mi guarda pescare, e ride."],
	["Giorno 365", "Un anno. Ha fatto una torta. Abbiamo deciso, insieme, di non parlarne più."],
	["Giorno 700", "Oggi ho fatto un incantesimo senza volere. Il faro ha un tetto nuovo. Il vecchio, se lo trovi, è in mare."],
	["Giorno 1204", "Ho sognato una torre. Mi sono svegliato che cadevo. Lei era già lì col caffè. Non ha chiesto niente."],
	["Giorno 1900", "Stamattina non c'era vento. Nemmeno a pranzo. Nemmeno adesso."],
	["Giorno 2100", "Il pescatore non si ricorda più come si chiama il suo cane. Lui ride. Io no."],
	["Giorno 2301", "Scrivo i nomi di tutto. Se trovi questa, si chiama «bottiglia»."],
	["Giorno 2554", "Se non torno, dille che era il caffè più cattivo del mondo, e che non ho mai saltato una tazza."]]
const BOTTIGLIE_FINE := ["Le hai ritrovate tutte e dieci?", "Le buttavi giù dalla scogliera. Io le ripescavo, di notte, e le portavo al largo con la barca.", ["Tu", "Perché?"], "Perché se no la corrente te le riportava tutte sotto casa. E ci restavi male."]

# ---------- quattro pesci che non stanno in nessun libro
const PESCI3 := {
	"nessuno": ["Pesce Nessuno", ["isole"], [0, 24], 0.5, [0.3, 1.6], "Betta", "Non ha nome, e ci sta benissimo. Questo l'ho scritto solo per me."],
	"campana": ["Pesce campana", ["isole"], [0, 24], 0.4, [1.0, 5.0], "Koi", "Quando apre la bocca, da qualche parte sotto di te suona mezzogiorno."],
	"cenere": ["Scorfano di cenere", ["isole"], [0, 24], 0.35, [0.6, 2.6], "Lionfish", "Dicono che esca dall'acqua già cotto. Non è vero. Quasi."],
	"capitano": ["Spada del Capitano", ["isole"], [18, 6], 0.12, [80.0, 160.0], "Swordfish", "Ha un nome graffiato sul fianco. Non il suo: quello di chi l'ha perso."]}
