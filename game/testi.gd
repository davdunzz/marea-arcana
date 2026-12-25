extends RefCounted
## Tutte le parole del gioco. Le righe dei dialoghi: "testo" parla il personaggio, ["Tu", "testo"] parli tu.

const INTRO := ["Acqua.", "Poi un nome, gridato da qualcuno. Il tuo, forse.", "Poi più niente."]

const PRIMO_DIARIO := [
	["Diario", "Oh. Finalmente. Ci hai messo una vita. Letteralmente, temo."],
	["Tu", "Un libro… che scrive da solo?"],
	["Diario", "Un diario. Il TUO diario: guarda la calligrafia. Pessima, vero? È la tua."],
	["Tu", "Non mi ricordo di averlo scritto. Non mi ricordo niente."],
	["Diario", "Lo so. Mi mancano quasi tutte le pagine, e a te manca quasi tutto il resto. Credo che le due cose siano collegate."],
	["Diario", "Quello che so è scritto in prima pagina: «Se leggi queste righe, sei tu. E sei un mago.»"],
	["Diario", "Il vento ha sparso le altre pagine per l'isola. Ne sento una vicina, dalle pietre a ovest. Cammina. E asciugati le mani, prima di toccarmi."]]

const DIARIO := {
	"pagina_lux": "Segui la luce dorata nel cielo: è lì che le mie pagine si nascondono.",
	"rune": "Lux. Il primo incantesimo che si insegna ai bambini. Tranquillo, non lo dico a nessuno.",
	"tobia": "Fumo. Dove c'è fumo c'è qualcuno. O un incendio. Speriamo qualcuno.",
	"pagina_vis": "Un'altra pagina, in alto. Ovviamente in alto. Mai una volta in un cassetto.",
	"blocchi": "Vis: sollevare senza toccare. Usavi questo incantesimo per rubare i biscotti, c'è scritto qui.",
	"albero": "Sotto la statua si è aperto qualcosa.",
	"pagina_ignis": "La prossima pagina è tra i rovi. Profuma di bruciato. Io, essendo di carta, preferirei aspettare qui.",
	"bracieri": "Ignis. Tienimi LONTANO.",
	"silenti": "Ombre! Silenti! Non hanno voce, non hanno nome. Vogliono i tuoi. Colpiscile!",
	"vela": "Se ne sono andate. Dietro quei rovi c'è della tela buona per una vela.",
	"pagina_ventus": "A nord-est l'aria canta. C'è una mia pagina che ci balla dentro.",
	"campane": "Tre campane senza corda. Il costruttore aveva un'idea precisa di chi dovesse suonarle.",
	"timone": "Che bel suono. Qualcosa ha risposto, sull'altare.",
	"pagina_nexus": "L'ultima pagina dell'isola è in cima al faro. Consiglio di non guardare giù.",
	"lente": "La vista! Laggiù c'è terra, dietro la tempesta. Se accendessimo questa lente, avremmo una rotta.",
	"ritorno": "Eccola, la nostra strada: una riga di luce sul mare. Torniamo da Tobia.",
	"barca": "Nexus, il più difficile: ricucire. Immagina la barca intera e poi convincila.",
	"imbarco": "Sale, legno e cattive idee. Andiamo.",
	"varco": "Tieni la prua sulla luce. Passa negli anelli d'oro, il vento ti aiuterà. Io chiudo gli occhi. Se li avessi.",
	"approdo": "Brumaria. Io questo posto lo conosco. Tu lo conosci. Le gambe se lo ricordano già. Attracca al molo.",
	"brezza": "Quella donna ha l'aria di chi comanda. O di chi ha perso una scommessa. Parliamole.",
	"olmo": "Una bacchetta! Le mani nude vanno bene per i calzini, non per la magia.",
	"berta": "Tre Sigilli per aprire la scuola. Il primo è tra i campi di Colledoro, a nord. Segui la strada.",
	"pale": "Eccomi! Cioè: eccone un pezzo, lassù, impigliato nelle pale.",
	"difesa": "Il sole cala troppo in fretta. Arrivano. Scutum, quando serve!",
	"spiga": "Bel lavoro. La vecchia al pozzo ci fissa da un'ora. Direi che sa qualcosa.",
	"elio": "Uno. Ne mancano due. A ovest, oltre il ponte, comincia la Selva Sussurrante. Sussurra davvero. Fischia a Nuvola: con {cavallo} fa prima.",
	"cervo": "Il cervo bianco. Nel mio margine c'è un tuo disegno: è lui. Non perderlo di vista.",
	"funghi": "La Quercia Madre. Dorme. Svegliamola con gentilezza: luce, non fuoco. LUCE, NON FUOCO.",
	"fonte": "La fonte è a nord-est della Quercia. C'è qualcuno di grosso, a guardia. E non è un ranger.",
	"cerchio": "Gelum. Finalmente qualcosa per quei monoliti che bruciano di viola, a ovest.",
	"ortica": "Due Sigilli! Per l'ultimo serve ricordare la strada. A Fangombra, a est, c'è una che vende ricordi.",
	"ingredienti": "Ninfee e funghi lunari. E ragni. Lei ha detto «forse ragni». Sono ragni.",
	"pozione": "Un fuocherello sotto al calderone. Piccolo. Ho detto piccolo.",
	"monaco": "Fulgur. Ora si sale: Brinalba, la montagna a nord-est. Mettiti qualcosa. Ah, non hai niente.",
	"drago": "È incatenata a quei cristalli. Spezzali! E schiva il fuoco, per amor mio!",
	"cura": "Non colpirla più. Guarda il petto: il Silenzio la tiene lì. Lux. Proprio Lux.",
	"cancello": "Tre Sigilli. TRE. Si va ad Astralba. Si va a casa, credo.",
	"ponte": "Hanno spezzato il ponte per tenere fuori qualcosa. O dentro. Ricucilo.",
	"eudora": "Queste torri… Hai inciso il tuo nome su un banco, là dentro. C'è scritto qui: «punizione, tre giorni».",
	"specchio": "Lo Specchio delle Maree. Non mostra come sei. Mostra chi hai scelto di essere.",
	"finale": "Manca una pagina sola.",
	"libero": "E adesso? Adesso si vola. Ci sono stelle cadute, forzieri, isole senza nome. Io porto l'inchiostro."}

const SPRONI := ["La linea dorata in alto indica dove andare. Lo dico così, per dire.", "Se ti perdi, premi {mappa}. La mappa l'ho disegnata io.", "Restare fermi è un modo lentissimo di arrivare.", "Sento un'altra pagina. O è fame. No, è una pagina.", "Coraggio. Il prossimo capitolo non si scrive da solo. Beh, tecnicamente sì."]
const LIBERO := ["Ci sono ancora stelle cadute da qualche parte. Di notte brillano.", "Sorvoliamo l'isola del lago? L'ultima volta c'era qualcosa di sepolto.", "Prova la corsa degli anelli sopra Astralba. Il record è il tuo. Di quando eri tu.", "Le balene cantano a sud. Voglio sentirle."]

const TOBIA := ["Il mare dà, il mare prende, il mare ti bagna i calzini.", "Tre anni qui. Ho dato un nome a ogni gabbiano. Si chiamano tutti Carlo.", "Se vedi una balena, saluta. Non costa niente."]
const TOBIA_1 := [
	"Fermo lì! Sei vivo, morto, o vendi qualcosa?",
	["Tu", "Vivo. Credo. Mi sono svegliato sulla spiaggia."],
	"Allora siamo in due. Tobia, pescatore. Naufrago da tre anni su questo sasso. Lo chiamano Scoglio di Nessuno. Prima di te mi pareva un nome esagerato.",
	"Ti ho visto accendere le pietre. Sei un mago. L'altra notte la tempesta ha portato te, un veliero a pezzi e un sacco di fogli volanti.",
	["Tu", "Le pagine del mio diario."],
	"Una è finita al tempio, in cima. Un'altra nel giardino di spine, una sulla rupe del vento. L'ultima l'ho vista entrare nel faro. Io lì non salgo: soffro di ginocchia.",
	["Tu", "E per andarsene dall'isola?"],
	"C'è uno scafo, giù alla caletta. Mancano l'albero, la vela e il timone. Se li trovi, e se la tua magia sa rimettere insieme le cose, si salpa.",
	"Comincia dal tempio. E ragazzo… se vedi delle ombre in piedi da sole, non ascoltarle. Non parlano. È quello il brutto."]
const TOBIA_2 := [
	"Il faro! L'hai acceso! In tre anni non ho mai… lascia stare, è il fumo negli occhi.",
	["Tu", "Ho tutto: albero, vela, timone."],
	"E laggiù c'è la rotta, dritta come una lenza. Porta a Brumaria. La terra dei maghi, dove c'è la scuola.",
	["Tu", "Vieni con me?"],
	"Io? No. Qui i gabbiani contano su di me. Ma tu vai. Uno che accende un faro spento da cent'anni non è nessuno.",
	"Lo scafo è lì, sulla caletta. Fagli vedere chi sei. Anche se non lo sai."]

const TRAVERSATA := ["La tempesta si chiude dietro di te come una porta.", "Per tre notti la barca segue una stella che non c'è sulle carte.", "All'alba del quarto giorno, l'odore della terra."]

const BREZZA := ["Lega bene quella cima. Il mare si offende.", "Le correnti a sud portano alle Isole Senza Nome. Portati da mangiare.", "Con la barca puoi risalire il fiume fino al lago. Pochi lo sanno."]
const BREZZA_1 := [
	"Alt! Molo privato, tariffa pubblica. Tre monete. Per te… niente. Da dove arrivi con quel guscio?",
	["Tu", "Dallo Scoglio di Nessuno."],
	"Da lì non arriva nessuno. Dalla tempesta, poi. Aspetta: hai le mani che fanno scintille. Sei uno di loro.",
	["Tu", "Di loro chi?"],
	"Dei maghi. Astralba, la scuola sulla rupe, a nord. È chiusa da mesi. Il ponte è a pezzi, il cancello sbarrato, e di notte per le strade girano i Silenti.",
	"Capitana Brezza, comunque. Questo è Portolume: l'unico porto dove le lanterne non si spengono mai. Finora.",
	"Vuoi un consiglio? Vai da Mastro Olmo, la bottega in piazza, dopo la fontana. Fa bacchette. E ricorda tutti quelli a cui ne ha data una."]

const OLMO := ["Undici pollici e mezzo di pessimo carattere, quella.", "Il legno ascolta. Le persone, meno.", "Ogni bacchetta è un ramo che ha deciso di fare altro."]
const OLMO_1 := [
	"Un momento, un momento… ecco. No. Non è possibile.",
	["Tu", "Ci conosciamo?"],
	"Io ho visto quelle mani quando erano alte così. Ti diedi una bacchetta, e tu incendiasti la tenda. QUELLA tenda.",
	["Tu", "Non ricordo niente. Nemmeno il mio nome."],
	"Allora non sarò io a dirtelo: i nomi, a Brumaria, sono la cosa più potente che c'è. Chi te lo ha tolto… o chi lo ha nascosto… aveva un buon motivo.",
	"La tua vecchia bacchetta si è spezzata. Ne ho tre sul bancone. Provale. Non sceglierai tu, naturalmente."]
const BACCHETTE := [
	["Bacchetta di quercia e brace", "Quercia, con un filo di brace nel cuore. Calda e ostinata. Fa magie color del miele."],
	["Bacchetta d'alga e luna", "Legno di deriva e luce di luna. Segue le maree, e chi sa aspettare. Magie verdi come il fondale."],
	["Bacchetta d'ebano e tempesta", "Ebano colpito dal fulmine, e sopravvissuto. Ti dice niente? Magie viola, e qualche scossa."]]
const BACC_LUCE := [Color(1.0, 0.75, 0.35), Color(0.35, 1.0, 0.75), Color(0.75, 0.35, 1.0)]
const OLMO_2 := [
	"Sì. Oh, sì. L'aria si è spostata. L'hai sentita anche tu.",
	"Ascolta bene. Il cancello di Astralba si apre solo con tre Sigilli. Quando arrivarono i Silenti, la preside li affidò a tre Custodi.",
	"Il Sigillo della Terra è a Colledoro, tra i campi. Quello della Radice nella Selva, a ovest. L'ultimo, della Vetta, lassù, dove nevica.",
	["Tu", "E se ci arrivo?"],
	"Allora entrerai dalla porta principale. Per una volta. Comincia dal mulino di Colledoro: basta seguire la strada verso nord.",
	"E porta rispetto alla bacchetta. Ti somiglia: ricorda più di quanto dica."]

const PORTO := ["Di notte chiudiamo le imposte. I Silenti non bussano.", "Hai visto le balene a sud? Mia nonna diceva che portano i sogni.", "Mastro Olmo parla con i rami. I rami, ogni tanto, rispondono.", "Il ponte lungo porta al faro. Bello, il tramonto da lassù.", "Dicono che Astralba avesse un soffitto pieno di stelle vere."]
const MERCATO := ["Pane alle alghe! Sa di alghe! Ma è pane!", "Tre monete per una zucca? Ai miei tempi la zucca pagava te.", "Quella porta a nord era sempre aperta. Adesso, di notte, no.", "Mio cugino ha visto la dragonessa. Dice che piangeva. Mio cugino però beve.", "Zeno vende stivali che corrono da soli. Io ne ho ancora uno, l'altro è scappato."]
const LIBRAIA := ["Questo libro morde solo i maleducati.", "Astralba ha chiuso sette anni fa, in una notte sola. Nessuno ricorda chi ha chiuso il cancello.", "Le stelle cadute? Raccoglile. Quattro bastano per sentirsi più grandi."]
const TEO := ["Da grande farò il drago!", "Mi insegni a fare BUM?", "Il mio gatto è un mago. Però non lo dice."]
const GUARDIA := ["Oltre la porta non garantisco niente. Nemmeno di qua, a dire il vero.", "Se vedi delle ombre in piedi: luce, poi fuoco. In quest'ordine.", "La strada a nord porta a Colledoro. A ovest c'è il ponte per la Selva."]
const OSTE := ["Zuppa, pane o pettegolezzi? La zuppa è finita.", "Il Polpo Sapiente non chiude mai. È il polpo che non vuole.", "Un mago mi ha pagato in stelle cadute, una volta. Le trovi in giro, di notte: ti fanno bene al mana."]
const MERCANTE := ["Prezzi onesti! Beh, prezzi.", "Le stelle cadute non le compro: quelle servono a te."]
const CAMPI := ["Il grano quest'anno canta. Preferivo quando stava zitto.", "Le ombre vengono dal bosco, la sera. Ma il mulino le infastidisce.", "Se cerchi Nonna Spiga, è al pozzo. È sempre al pozzo."]
const BERTA := ["La farina è finita ovunque. Di nuovo.", "Quel mulino ha più anni di me e si lamenta meno.", "Torna quando vuoi. Ma pulisciti le scarpe."]
const BERTA_1 := [
	"Se sei venuto per la farina, mettiti in fila. Se sei venuto per le ombre, sei la mia persona preferita.",
	["Tu", "Mi manda Mastro Olmo. Cerco il Sigillo della Terra."],
	"Quello ce l'ha mia nonna, e non lo dà a chiunque passi. Però io ho un problema e tu hai una bacchetta.",
	"Le pale si sono fermate. C'è un foglio incastrato lassù, e brilla. Da quando è lì, ogni sera i Silenti si fanno più vicini.",
	["Tu", "Un foglio che brilla. È mio."],
	"Allora riprenditelo! Con il vento, magari. Un bel colpo secco verso le pale."]
const SPIGA := ["Io ero al pozzo prima del pozzo.", "Chi semina vento, qui, fa girare il mulino.", "Mangia qualcosa. Sei tutto magia e ossa."]
const SPIGA_1 := [
	"Avvicinati, che la vista è quella che è. Mmh. Sì. Sei tornato.",
	["Tu", "Anche lei mi conosce?"],
	"Tu venivi qui d'estate a rubare le pesche. Ti ho lasciato fare: ne prendevi una e ne salvavi dieci dalle gazze.",
	"Hai difeso il mulino senza sapere perché. È così che si riconosce un Custode, sai? Non da quello che ricorda. Da quello che fa.",
	"Ecco il Sigillo della Terra. Pesa, vero? È giusto che pesi.",
	["Tu", "Chi erano, i Silenti?"],
	"Persone. Maghi, molti. Il Silenzio ha preso i loro nomi, e senza nome non si sa più a chi tornare. Vai nella Selva. Cerca Elio, oltre il ponte.",
	"E non andarci a piedi, che mi fai pena. Prendi Nuvola: è vecchia come me, ma corre come una bugia. Fischia, e arriva."]
const ELIO := ["Se un albero ti saluta, rispondi. È educazione.", "I cervi li conto ogni sera. Ne avanza sempre uno.", "Non lasciare il sentiero di notte. Di giorno, nemmeno."]
const ELIO_1 := [
	"Piano. Più piano. Hai spaventato uno scoiattolo che conoscevo.",
	["Tu", "Cerco il Sigillo della Radice."],
	"Lo custodisce la Quercia Madre. Ma dorme da quando i monoliti hanno preso fuoco. Fuoco viola: non scalda e non si spegne.",
	"Il bosco però ti ha notato. Guarda là, tra i tronchi. Il cervo bianco. Non si faceva vedere da mesi.",
	"Seguilo. Se ti fermi, ti aspetta. È più paziente di me."]
const QUERCIA := "La Quercia si è mossa. Dice… «la fonte». Dice che un Signore dei Silenti beve la sua acqua."
const ORTICA := ["Non toccare i barattoli. Quello ti sta guardando.", "Le ranocchie? Coro stabile. Pagate.", "Il fango fa benissimo alla pelle. A chi ce l'ha."]
const ORTICA_1 := [
	"Ah! Ti aspettavo martedì. Quale martedì non ha importanza.",
	["Tu", "Mi hanno detto che qui si trovano i ricordi."],
	"Qui si trova quello che si è perso. Ortica, piacere. Strega, cuoca, e unica persona sensata di questa palude.",
	"Tu non hai perso la memoria, caro. Te la sei tolta. C'è un taglio netto, si vede da qui. Lavoro di fino. Il tuo.",
	["Tu", "Perché avrei dovuto farlo?"],
	"Chiediamolo a te. Mi servono tre ninfee e tre funghi lunari. Le ninfee stanno in mezzo all'acqua, e l'acqua ha dei denti. Congelala.",
	"E forse ragni. Forse."]
const ORTICA_2 := [
	"Perfetto! Profuma di temporale e di compiti non fatti. È pronta.",
	["Tu", "Che cosa vedrò?"],
	"L'ultima cosa che hai voluto dimenticare. Bevi. Tutto. Non si lascia mai un ricordo a metà."]
const VISIONE := [
	"Una torre. Notte. Le campane di Astralba che suonano tutte insieme.",
	"Il Silenzio sale le scale come acqua nera. Mangia i nomi incisi sui banchi, uno per uno.",
	"Tu hai la mano sul diario. Qualcuno ti grida di non farlo.",
	"«Se non ho un nome, non può prenderlo. Se non ricordo dov'è la porta, non può aprirla.»",
	"Strappi le pagine. Le dai al vento. E poi salti.",
	"Non ti hanno rubato la memoria. L'hai nascosta tu, per salvare tutti gli altri."]
const VIANDANTI := ["Il passo per Brinalba è qui sopra. Copriti, che il vento morde.", "Ho visto una dragonessa piangere. Non è uno spettacolo che si dimentica.", "A nord-ovest c'è Borgosalice. Il paese dei maghi. Vendono scope."]
const ROVINE := ["Vetusta! Tremila anni! E qualcuno ci ha inciso «Nico ama Viola».", "Il foliage qui è sempre d'autunno. Nessuno sa perché. Io ho sette teorie.", "Non toccare quella colonna. Neanche quella. Ecco, l'hai guardata."]
const MONACO := ["…", "Il voto di silenzio è sospeso il giovedì.", "La montagna non è alta. Siamo noi che partiamo dal basso."]
const MONACO_1 := [
	"…",
	["Tu", "Buongiorno. Cerco il Sigillo della Vetta."],
	"…",
	["Tu", "Lei… ha fatto voto di silenzio?"],
	"No. Prendevo fiato. Sono seicento gradini. Fratello Anselmo.",
	"Il Sigillo lo porta al collo Cenerina, la dragonessa. È dolce come il pane. O lo era, prima dei cristalli.",
	"Il Silenzio le ha piantato attorno tre schegge nere. Soffre, e chi soffre brucia tutto. Nessuna spada le ha scalfite.",
	["Tu", "E un fulmine?"],
	"Ecco una domanda che nessuna spada ha mai fatto. È appena sopra di noi. Non farle male più di quanto serve, figliolo."]
const DRAGO := [
	["Cenerina", "…Silenzio. No. Non più. Sento il vento. Sento il mio nome."],
	["Tu", "Stai bene?"],
	["Cenerina", "Piccolo mago. Hai la voce di quello che mi lesse una storia, quando ero uovo. Non conosco due voci uguali."],
	["Cenerina", "Prendi il Sigillo della Vetta. E quando alzerai gli occhi, cercami: volerò sopra Brinalba finché ci sarà cielo."],
	["Cenerina", "Vai ad Astralba. Quello che hai chiuso fuori sta imparando a bussare."]]
const SILVANO := ["Le lezioni sono sospese, i compiti no.", "Il cancello è poco oltre il paese, in cima alla salita.", "Astralba ha centoquarantadue scale. Una non porta da nessuna parte, ed è la più affollata."]
const STUDENTI := ["Quando riaprono, io mi siedo sotto alle candele. Una volta una mi è caduta nella zuppa.", "Casa Faro, Casa Abisso o Casa Tempesta? Io Abisso. Si vede, no?", "Il professor Silvano ha trasformato il compito in rana. Giuro. Gracida ancora.", "Raccontano che uno studente saltò dalla torre col suo diario. Il giorno dopo i Silenti sparirono dalla scuola.", "Nella Sala Grande il soffitto è cielo. Se piove, piove a metà."]
const EUDORA := ["Astralba è di nuovo sveglia. Senti? Le scale litigano.", "Il Silenzio non è finito. Ma ora sa che rispondiamo.", "Le biblioteche apriranno presto. E con loro, il Libro Secondo."]
const EUDORA_1 := [
	"Sei entrato dalla porta principale. Devo segnarmelo.",
	["Tu", "Preside Eudora?"],
	"Eudora Altomare. E tu sei la persona che mi ha fatto prendere lo spavento più grande della mia vita, da quella torre lassù.",
	["Tu", "Nella visione qualcuno gridava di non farlo."],
	"Ero io. Avevo torto. Il Silenzio cercava te: il tuo nome apriva l'ultima porta. Togliendotelo, hai chiuso la serratura con la chiave dentro.",
	"Ma adesso i Silenti camminano fuori da qui, e una chiave perduta non protegge nessuno. È ora che tu te lo riprenda.",
	"Lo Specchio delle Maree è dietro di me. Ti farà tre domande. Rispondi senza pensarci troppo: se ne accorge."]
const SPECCHIO := [
	[["Specchio", "Il mare si ritira e lascia tre cose sulla sabbia. Quale raccogli?"], ["Una lanterna ancora accesa", "Una conchiglia che respira", "Una bussola che gira a vuoto"]],
	[["Specchio", "Un amico ha torto, e tutti lo guardano. Che cosa fai?"], ["Mi metto accanto a lui", "Gli parlo dopo, da solo", "Lo dico, e subito"]],
	[["Specchio", "La porta è chiusa. Dietro c'è quello che hai dimenticato."], ["Busso", "Ascolto", "La butto giù"]]]
const CASE := [["Casa Faro", Color(1.0, 0.78, 0.30), "Chi resta acceso per gli altri"], ["Casa Abisso", Color(0.25, 0.85, 0.85), "Chi ascolta ciò che sta sotto"], ["Casa Tempesta", Color(0.72, 0.42, 1.0), "Chi non aspetta che smetta"]]
static func eudora_2(nome: String, casa: String) -> Array:
	return ["%s. Bentornato a casa, %s." % [casa, nome],
		["Tu", "%s. Sì. È il mio nome." % nome],
		"Sentitelo tutti, e ricordatelo: finché qualcuno lo pronuncia, il Silenzio non può averlo.",
		["Diario", "%s! Certo! C'era scritto in copertina, sotto la macchia di marmellata. Potevo dirtelo subito." % nome],
		"Manca una pagina sola, al tuo diario. È rimasta qui ad aspettarti, per tutto questo tempo. Vai a prenderla."]
const FINALE := ["Il Silenzio ha imparato a bussare.", "Ma stanotte, ad Astralba, ogni finestra è accesa.", "Fine del Libro Primo"]

const MESTIERI := {
	"drusiano": ["Il ferro è come la gente: se lo scaldi, ascolta.", "Tre colpi per la forma. Il quarto è per me.", "Faccio chiodi. Tutti vogliono spade, ma poi le case stanno su coi chiodi.", "Se senti fischiare, non è il mantice. Sono io. Sono di buon umore."],
	"iole": ["Ssst. Stanno decidendo.", "Nando parla coi pesci. Io li ascolto. Ne prendo il doppio.", "Il vento gira a sud. Non mi piace: a sud non c'è niente, sulle carte.", "Il mare rende tutto. Tranne le ancore e le scuse."],
	"gildo": ["Questa l'ho scritta io! Cioè, me la ricordo da qualche parte.", "Vieni stasera alla taverna. Si balla. Bruno fa finta di no, poi balla.", "Una canzone è un nome lungo. Prova a rubarmelo, uno così lungo.", "Suono le stesse quattro note. È l'ordine che cambia."],
	"adele": ["Questi fiori crescono solo se gli racconti la giornata. Oggi è stata lunga, vero, belli?", "Il salice ha freddo ai piedi. Gli ho fatto un tappeto.", "Non calpestare lì. No, nemmeno lì. Ecco, resta in aria.", "Ogni fiore ha il suo cartellino col nome. L'ho messo io, dopo i Silenti. Per sicurezza."],
	"paesano3": ["Legna per l'inverno. Quale inverno? Uno a caso.", "Chiedo sempre permesso all'albero. Non ha mai detto di no.", "Elio dice che i lupi hanno paura del rumore. Allora faccio rumore."],
	"paesano1": ["Il grano canta, qui. La mattina è stonato.", "Stanotte gli spaventapasseri… lascia stare.", "La schiena? Quale schiena?"],
	"paesana1": ["Un seme, un nome. Mia nonna li chiamava uno per uno.", "Se incontri Nonna Spiga, dille che ho finito la fila.", "Quest'anno il raccolto è più alto di te. Senza offesa."],
	"paesano2": ["Scavo un pozzo. O una buca. Dipende da come va.", "Ho trovato un cucchiaio! È del settecento. O di mia zia.", "Più giù è fresco. Un giorno resto lì."]}
