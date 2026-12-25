extends RefCounted
## Le parole del Libro Secondo. Come in testi.gd: "testo" parla il personaggio, ["Tu", "testo"] parli tu.

const NOMI := ["Ada", "Baldo", "Celeste", "Dario", "Elvira", "Furio", "Gemma", "Ines", "Lapo", "Marta", "Nerina", "Omero", "Pia", "Rocco", "Selene", "Tullio", "Uma", "Vito", "Zeno", "Isotta", "Folco", "Leda", "Milo", "Tosca", "Quinto", "Egle", "Ruggero", "Dalia", "Ivo", "Norma"]

const APERTURA := ["Quella notte dormi in un letto.", "Il tuo, a quanto pare: sa di marmellata.", "Per la prima volta da sette anni, nessuno sogna niente."]

const DIARIO := {
	"risveglio2": "Buongiorno! Hai dormito nove ore. Io ho contato le assi del soffitto. Sono quarantasei.",
	"colazione": "Colazione. Finalmente un capitolo con del cibo.",
	"pozioni": "Pozioni, nei sotterranei. Io resto chiuso, grazie. L'umidità mi arriccia gli angoli.",
	"nico": "Quel bambino ti guarda da mezz'ora. O sei famoso o hai dell'inchiostro in faccia. Tutt'e due.",
	"duelli": "La Sala dei Duelli, a est. Ricorda: {schiva} per schivare. E per l'amor del cielo, non di faccia.",
	"biblioteca": "La biblioteca, primo piano a ovest. Il mio posto preferito al mondo. Comportati bene, mi conoscono.",
	"volo": "Volo, in cortile. Io vado nella tasca interna. Quella con il bottone.",
	"creature": "Elio insegna. E parla. Più di sei parole di fila. Devono averlo minacciato.",
	"stelle": "La torre dell'astronomia, in cima al Salone. Si passa dal secondo piano. Portati una sciarpa.",
	"mattino2": "Non mi piace. Stanotte ho sentito tre colpi. E poi una vocina che rispondeva.",
	"tracce": "L'ho scritto. «Nico, primo anno.» Pagina quarantuno. Non è un errore, e non sei pazzo. Cerchiamo le prove.",
	"vetusta": "L'incisione di Vetusta! Quello che è scritto resta, lo ha detto lui. Andiamo a vedere se resta davvero.",
	"viola2": "Portiamole il calco. Le mani ricordano cose che la testa ha perso. Tu ne sai qualcosa.",
	"registro": "Il Registro dei Nomi, in fondo alla biblioteca, dietro la cancellata. Di notte. Con le armature sveglie. Splendida idea.",
	"eudora2": "Hai visto la calligrafia? È la tua. Sette anni fa, tu sapevi già tutto. Dalla preside. Subito.",
	"scala142": "La centoquarantaduesima scala. Secondo piano, parete ovest. Quella dove stanno tutti seduti.",
	"nomi": "Buio pesto. Lux, per favore. Io brucio, ma mi spavento anche.",
	"statue": "Due dischi d'oro, due blocchi di pietra. Con Vis. Le armature non mi piacciono: sono troppo ferme.",
	"salto": "Là in mezzo non c'è niente. Lo vedi anche tu, che non c'è niente. Tieni accesa Lux e guardalo meglio.",
	"bracieri2": "Quattro bracieri e una filastrocca. Le filastrocche, nei sotterranei, non sono mai per bambini.",
	"porta": "Eccola. L'ultima porta. Sette anni fa ti sei buttato da una torre pur di non trovarti qui.",
	"aurelio": "Non è un mostro. Guarda come cammina: sembra uno che ha perso gli occhiali. Però colpisce FORTE.",
	"ritorno2": "Nico c'è. Viola c'è. Tu ci sei. Io ci sono, anche se umido. Torniamo su.",
	"festa": "Lanterne! In Sala Grande! E c'è la torta. Io non mangio, ma mi piace guardare."}

const SPRONI := ["La linea dorata indica la porta giusta. Le scale, purtroppo, hanno le loro idee.", "Con M vedi la pianta della scuola. L'ho disegnata io, a memoria. La tua.", "Una lezione al giorno toglie il Silenzio di torno.", "Hai provato a rifare una lezione? Il voto si può migliorare. Il mio carattere no.", "{infuso} per bere un infuso, {schiva} per schivare. Ripetilo con me. Io non posso, sto leggendo."]
const LIBERO := ["Il Circolo dei Duelli ha ancora qualcuno che ti aspetta. La Tramontana ti guarda storto apposta.", "Mancano delle figurine dei Presidi. Lo so che le stai cercando anche tu.", "Il professor Silvano rivuole le sue rane. Cioè i suoi compiti. È complicato.", "Potremmo scendere a leggere due nomi. Fa bene a loro. E un po' anche a noi.", "Ci sono ancora stelle cadute, là fuori. Di notte brillano."]

# ---------- Atto primo: la scuola
const TOMMASO_1 := [
	"Buongiorno! Cioè, bentornato. Cioè… non so come si saluta uno che è saltato dalla torre.",
	["Tu", "«Buongiorno» va benissimo."],
	"Tommaso, prefetto. Questa è la tua sala comune, e quello lassù è il tuo letto. Lo era già. Nel cassetto c'è ancora un tuo panino. Non aprirlo.",
	"La preside riapre le lezioni oggi. Le mancavano quattro professori, e dice che glieli hai trovati tu, strada facendo.",
	["Tu", "Io?"],
	"Lo dice lei. Scendi in Sala Grande per la colazione: esci di qui, giù per lo scalone, porta a sud. Se una scala si muove, lasciala fare. Si offende."]
const TOMMASO := ["Non si corre nei corridoi. Si cammina in fretta con aria colpevole.", "Se una scala ti porta nel posto sbagliato, forse era quello giusto. Forse. Io non rischierei.", "Ho contato tutti a colazione. Conto sempre tutti."]
const EUDORA_3 := [
	"Silenzio, per fav… No. Ritiro. Quella parola non la uso più. Ascoltatemi, ragazzi.",
	"Astralba riapre. Mi mancavano quattro professori, e il vostro compagno me ne ha portati quattro senza saperlo.",
	"Ortica insegnerà Pozioni. Elio, Creature. Fratello Anselmo, Astronomia: chi capisce quando sta parlando alzi la mano. E la Capitana Brezza, Volo.",
	["Capitana Brezza", "Il vento è vento. Però io resto a terra, che sia chiaro."],
	"I duelli restano alla Maestra Tramontana. Non se n'è mai andata: nessuno ha avuto il coraggio di chiederglielo.",
	"Le tre clessidre contano i punti delle Case. Alla Festa delle Lanterne, la Casa con più punti tiene la Coppa per un anno.",
	["Tu", "E io da dove comincio?"],
	"Dal basso, come tutti. Pozioni, nei sotterranei: dal Salone delle Scale, porta a ovest.",
	"E… un'ultima cosa. Se di notte senti bussare da una porta che non c'è, non rispondere. Vieni da me."]
const ORTICA_3 := [
	"Eccoti. Ti aspettavo martedì, e per una volta è martedì.",
	["Tu", "Professoressa Ortica. Suona bene."],
	"Suona come una condanna. Allora: Infuso di Marea. Rimette in piedi chi è caduto, e nove volte su dieci non lo fa brillare.",
	"La ricetta è sulla lavagna, gli ingredienti sulla dispensa. Prendi un barattolo, portalo al calderone, versalo. Nell'ordine giusto.",
	"Se sbagli te ne accorgi: fa «puf». Se sbagli molto, me ne accorgo io."]
const ORTICA_4 := [
	"Fammi vedere. Mmh. Colore giusto, odore discutibile, nessuna esplosione. Per Astralba è un'ottima annata.",
	"Tre boccette. Tienile in tasca, e quando ti fai male bevine una: tasto {infuso}. Se finiscono, torna: il calderone è sempre lì.",
	["Tu", "Le manca, la palude?"],
	"Mi mancano le ranocchie. Qui stonano tutti."]
const ORTICA := ["Mescolare è un'arte. Girare a vuoto pure, e vedo che ti riesce.", "Il barattolo sul terzo scaffale non è un ingrediente. È un ex studente. Scherzo. Credo.", "Se il calderone borbotta, borbotta anche tu. È buona educazione."]
const NICO_1 := [
	"Ehi! Tu sei quello della torre! Nico, primo anno. Posso chiederti una cosa? È per un amico.",
	["Tu", "Per un amico."],
	"Questo amico… cioè io… ha inciso una cosa su una colonna, a Vetusta. Con un coltellino. Secondo te si può cancellare?",
	["Tu", "«Nico ama Viola»?"],
	"L'HAI LETTA?! L'hanno letta TUTTI?! …Va bene. Ormai è scritta. Quello che è scritto resta, no?",
	"E poi… stanotte ho sentito bussare. Dalla scala, quella che non porta da nessuna parte. Tre colpi. Gentili.",
	["Tu", "Non rispondere."],
	"No, no, certo. …Però, se chiede «chi è?», è un po' maleducato non dire il proprio nome.",
	"Sei forte. Ci vediamo a Duelli! Io mi siedo vicino a Viola. Cioè: dietro. Cioè: lontano, ma in linea."]
const NICO := ["Oggi ho fatto volare una piuma. Era ancora attaccata alla gallina, però.", "Viola ha riso. Non con me. Però nella mia direzione.", "Da grande voglio essere te, ma con i piedi per terra."]
const NIVES_1 := [
	"Sette anni di ritardo. Seduto. No: in piedi. Sulla pedana.",
	["Tu", "Maestra Tramontana?"],
	"Nives Tramontana. Qui non si impara a vincere: si impara a restare interi. Il resto viene da sé.",
	"Primo: la schivata. Tasto {schiva}, e una direzione. Per un istante non ci sei, e il colpo passa. Il manichino tira. Tu, non esserci."]
const NIVES_2 := [
	"Accettabile. Secondo: la parata. Scutum tenuto alto è un ombrello. Scutum alzato all'ultimo istante è uno specchio.",
	"Aspetta. Aspetta ancora. Quando il colpo ti sta già rovinando la giornata: adesso. E torna a chi l'ha mandato."]
const NIVES_3 := [
	"Bene. Hai la faccia di uno che ha capito e non sa spiegarlo. È così che funziona.",
	"Ora con qualcuno che pensa. Più o meno. Livio: in pedana."]
const LIVIO_1 := [
	["Livio", "Quindi saresti tu, la leggenda. Ti facevo più alto."],
	["Livio", "Livio Corvara, Casa Tempesta. Imbattuto da sempre. Cioè da sette anni. Cioè… da ieri. Non è chiaro."],
	["Tu", "Prima l'inchino?"],
	["Livio", "Prima l'inchino. Poi ti siedi per terra."]]
const LIVIO_2 := [
	["Livio", "…Avevo la manica impigliata."],
	["Maestra Tramontana", "Nel braccio, Corvara. Ce l'hai attaccata al braccio. Trenta punti a chi è rimasto in piedi."],
	["Livio", "Rivincita. In volo. Lassù non ci sono manichini a cui dare la colpa. Cioè: che possano darla a me. Cioè…"],
	["Livio", "Hai capito."]]
const NIVES := ["Il Circolo dei Duelli è aperto. Il coraggio lo porti tu.", "La bacchetta non è un mestolo.", "Ho visto duelli finire con un inchino e inchini finire in infermeria."]
const LIVIO := ["Non ti sto guardando. Sto guardando il muro. Tu sei davanti.", "Ho lucidato la bacchetta due volte. Per te. Cioè, contro di te.", "Mio padre dice che i Corvara non perdono mai. Mio padre non fa Volo con te."]
const QUINTO_1 := [
	"(sottovoce) Piano. Piano! I libri hanno appena preso sonno.",
	["Tu", "(sottovoce) Lei è il bibliotecario?"],
	"(sottovoce) Quinto Sottovoce. Sì, è il mio vero nome. Sì, me lo dicono tutti.",
	"(sottovoce) Tre volumi sono scappati: «Storia delle Fughe», primo, secondo e terzo. Volano qui attorno e si danno delle arie.",
	"(sottovoce) Li prenda con Vis. Con gentilezza: li guardi, e tiri a sé. Sono libri, non zanzare."]
const QUINTO_2 := [
	"(sottovoce) Tutti e tre. E senza nemmeno un orecchio alla pagina. Guardi, guardi qui, l'ultimo capitolo.",
	"(sottovoce) «Astralba fu chiusa nella notte del…», e poi bianco. Non strappato: bianco. Come se quella notte non ci fosse mai stata.",
	["Tu", "Quanto tempo è passato, da allora?"],
	"(sottovoce) Io mi sono addormentato su questo banco, e mi sono svegliato su questo banco. Fuori, dicono, sono passati sette anni.",
	["Tu", "La Capitana Brezza dice mesi."],
	"(sottovoce) Chi va a memoria dice mesi. Chi legge i vecchi giornali dice sette anni. La memoria si può mangiare, giovane. L'inchiostro fa più fatica.",
	"(sottovoce) Se un giorno sparisse qualcosa di importante… cerchi dov'è scritto. Prima che finiscano di cancellarlo."]
const QUINTO := ["(sottovoce) Quel libro lì russa. Lo tenga chiuso.", "(sottovoce) La Sezione Muta è chiusa. No, nemmeno per un minuto. No, nemmeno per lei.", "(sottovoce) Abbiamo quarantamila volumi. Quarantunomila, quando si riproducono."]
const BREZZA_2 := [
	"Eccoti! Lezione uno: il vento non è tuo amico. Lezione due: nemmeno tuo nemico. Lezione tre: io da qui non mi muovo.",
	["Tu", "Ma lei insegna Volo."],
	"Io insegno il VENTO. Quello lassù e quello in mare sono parenti stretti. Volare è solo cadere con metodo, e il metodo ce lo metti tu.",
	"Dodici anelli attorno al castello. Passaci dentro, e resta davanti a quello col ciuffo. Quando sei pronto, sali sulla scopa."]
const LIVIO_3 := [
	["Livio", "Avevo il sole negli occhi!"],
	["Capitana Brezza", "Il sole era dietro di te, ragazzo. E pure tu eri dietro. A lui."],
	["Livio", "…Voli bene. L'ho detto. Se lo ripeti, nego."]]
const BREZZA := ["Se guardi giù, guarda giù con convinzione.", "Il segreto del volo? Atterrare lo stesso numero di volte che decolli.", "Un gabbiano mi ha fatto l'occhiolino. Non mi fido."]
const ELIO_2 := [
	"Piano. Più piano. Ancora. Ecco: adesso vai alla velocità di un albero.",
	["Tu", "Professor Elio, giusto?"],
	"Elio basta. La vedi, laggiù? Volpe-lanterna. Si accende solo per chi non ha fretta. Ne saranno rimaste nove.",
	"Quando ti dà la schiena, avvicinati. Camminando, mai di corsa. Quando si volta, tu sei un albero. Gli alberi non si muovono.",
	"Di solito."]
const ELIO_3 := [
	"Non ci credo. Si è seduta. Guarda la coda: si è accesa.",
	"Se una volpe-lanterna ti sceglie, ti segue finché campa. E campa parecchio. Devi darle un nome: qui i nomi contano."]
const VOLPE_NOMI := ["Brace", "Candela", "Biscotto"]
const ELIO := ["La volpe ti segue? Bene. Non voltarti a controllare: si vergogna.", "I cervi li conto anche da qui. Ne avanza sempre uno.", "Insegnare è come il bosco: se parli troppo scappano tutti."]
const ANSELMO_2 := [
	"…",
	["Tu", "Buonasera, Fratello Anselmo."],
	"…Un momento. Sono centoquarantuno scale.",
	["Tu", "Non centoquarantadue?"],
	"Quella non porta qui. Non porta da nessuna parte. Eppure stasera, passandoci accanto, ho sentito qualcuno salire.",
	"Alza gli occhi. Le stelle non sono sparse a caso: sono frasi a cui mancano le righe. Con Lux, unisci quelle che si accendono, una dopo l'altra."]
const STELLE_NOMI := ["La Nave", "Il Faro", "La Dragonessa"]
const STELLE_FRASI := ["La Nave. La seguono quelli che partono. E anche quelli che non trovano più la via del ritorno.", "Il Faro. Non si muove mai. È il suo unico pregio, ed è quello che serve.", "La Dragonessa. Cenerina ne va fierissima. Dice che le somiglia di profilo."]
const ANSELMO_3 := [
	"Bravissimo. Tre frasi, senza un errore di… Aspetta.",
	"Là. Accanto al timone della Nave. C'era una stella. Un attimo fa sapevo come si chiama.",
	["Tu", "Si è spenta."],
	"Le stelle ci mettono mille anni, a spegnersi. Questa ci ha messo il tempo di voltarsi. Chiudi bene la porta, stanotte."]
const ANSELMO := ["…", "Il cielo non è lontano. Siamo noi che teniamo la testa bassa.", "Il voto di silenzio non vale durante le lezioni. Peccato."]
const NICO_2 := [
	"Hai visto? Viola mi ha prestato la sciarpa! Cioè: l'ha persa, e io l'ho trovata. Domani gliela ridò.",
	"Domani glielo dico. Giuro. Ho preparato un discorso. Sono quattro parole, ma le ho provate tantissimo.",
	["Tu", "Buonanotte, Nico."],
	"Buonanotte! A domani!"]

# ---------- Atto secondo: la notte che manca
const NOTTE := ["Nella notte, tre colpi. Gentili.", "Una voce domanda: «Chi è?»", "E una voce piccola, educata, risponde."]
const VIOLA_1 := [
	"Ciao! Cerchi qualcuno?",
	["Tu", "Nico. È già sceso?"],
	"Chi?",
	["Tu", "Nico. Primo anno. Quello che… Nico."],
	"Non c'è nessun Nico, al primo anno. …Che strano, però. L'hai detto e mi si sono gelate le mani.",
	["Diario", "Io ce l'ho scritto. «Nico, primo anno, chiede se un'incisione si può cancellare.» Pagina quarantuno. C'è anche una macchia di marmellata."],
	["Tu", "Non sono pazzo."],
	["Diario", "Su questo pubblicheremo un'errata corrige. Ma Nico esisteva."]]
const TRACCE := {
	"letto": [["Diario", "Il quarto letto. Rifatto, liscio, freddo. Nessuno ci dorme, dicono tutti."], ["Tu", "Sotto il cuscino c'è una sciarpa. Con una V ricamata."], ["Diario", "Tienila. È la cosa più vera che abbiamo trovato oggi."]],
	"calderone": [["Diario", "Il calderone vicino al tuo. L'etichetta è bianca. Non strappata: bianca."], ["Tu", "Ieri c'era scritto qualcosa, con una stellina sopra la i."], ["Ortica", "Conto cinque calderoni e quattro studenti. O sono diventata scema io, o è diventato scemo il mondo. E io sto benissimo."]],
	"conto": ["Ventitré. Ieri sera ne ho contati ventiquattro.", ["Tu", "Magari hai sbagliato."], "Io non sbaglio MAI a contare. È l'unica cosa che so fare. …Perché ho freddo?", "Se scopri chi manca, dimmelo. Gli tengo il posto. Non so a chi, ma glielo tengo."]}
const TULLIO := [
	"Sei tu! Aiuto! L'archeologia mi si cancella sotto il naso!",
	["Tu", "L'incisione sulla colonna?"],
	"C'erano DUE nomi, ieri! «Qualcuno ama qualcun altro»! Adesso ce n'è uno solo, e quelle ombre stanno grattando via anche quello!",
	"Le mandi via, la prego! Io ho solo un pennellino!"]
const COLONNA := [
	["Tu", "«……… ama Viola.» La prima parola non c'è più."],
	["Diario", "Guarda controluce. I graffi seguono ancora le lettere. La pietra ha la testa più dura delle persone."],
	["Tu", "N… I… C… O."],
	["Diario", "Quello che è scritto resta. Bisogna solo tornare a scriverlo. Appoggia il foglio, strofina. Ecco: un calco. Portiamolo a Viola."]]
const VIOLA_2 := [
	"Ancora tu. …Che cos'è quel foglio?",
	["Tu", "Leggilo. Ad alta voce."],
	"«Nico ama…» …Oh.",
	"Non so chi sia. Non lo so, giuro. Però so che ride quando inciampa. Come faccio a saperlo?",
	["Tu", "Questa è la tua sciarpa. L'aveva lui."],
	"L'avevo persa apposta. …Volevo che la trovasse qualcuno. Non mi ricordo CHI. Perché non mi ricordo chi?!",
	"I colpi vengono dalla scala che non porta da nessuna parte. Li sento anch'io, da tre notti. Quinto ha un Registro con tutti i nomi, in fondo alla biblioteca. Se lì c'è ancora il suo, si può riprendere.",
	"Prendi questa: è una conchiglia di Casa Abisso, io ho la gemella. Quello che senti tu, lo sento io. Trovalo. Per favore."]
const FIAMMETTA_1 := [
	"Psst! Viola mi ha detto tutto. Di notte la biblioteca la guardano le armature. Ferruccio e l'altro Ferruccio.",
	"Hanno una lanterna e zero fantasia: se non ti illuminano, per loro non esisti. Resta dietro gli scaffali e muoviti quando ti danno le spalle.",
	["Tu", "E se mi vedono?"],
	"Ti riaccompagnano alla porta e ti tolgono cinque punti. È successo a un'amica. Quaranta volte.",
	"La leva della cancellata è in fondo, a destra. Vai, vai!"]
const REGISTRO := [
	["Diario", "Il Registro dei Nomi. Tutti quelli che sono passati da qui. Leggi piano: sono permalosi."],
	["Tu", "Quest'anno, primo corso. «……» C'è una riga bianca. L'inchiostro è ancora umido."],
	["Diario", "Lo stanno cancellando adesso. Siamo in tempo. E guarda la prima pagina, in alto: un'altra riga raschiata. Vecchia, vecchissima."],
	["Tu", "«A……… Altomare, Preside.» Come Eudora. E sotto c'è una nota. Questa è…"],
	["Diario", "La tua calligrafia. Pessima come sempre."],
	["Tu", "«Se leggi questo, sei tornato. La porta è dietro la scala. Non cercarla con il tuo nome: è quello che vuole.»"]]
const EUDORA_4 := [
	"Siediti. Aspettavo che mi facessi la domanda giusta.",
	["Tu", "Chi è Nico?"],
	"Non lo so. Ma so che cosa vuol dire quando uno chiede di qualcuno, e nessun altro lo conosce.",
	["Tu", "La notte che manca."],
	"È durata sette anni. Per noi, qui dentro, una notte sola: ci siamo addormentati col Silenzio sulle scale, e ci siamo svegliati con la polvere nelle tazze.",
	"Quando sei saltato, hai chiuso l'ultima porta da fuori. E la porta, per restare chiusa, si è tenuta la notte.",
	["Tu", "E prima di me? Chi la teneva chiusa?"],
	"…Ecco. Vedi? Io so che c'era qualcuno. Il quadro grande, nel Salone: una sedia vuota e una targa grattata. Ogni mattina lo saluto. Non so chi sto salutando.",
	"E preparo sempre due tazze di tè. Da quarant'anni. Bevo da una.",
	["Tu", "Il Registro dice «A… Altomare»."],
	"Altomare. …Vai. La scala è quella dove stanno tutti seduti. Da bambina credevo che fosse un difetto di costruzione: «non porta da nessuna parte».",
	"Poi ho capito che è un indirizzo. Non porta da nessuna parte: porta da Nessuno."]
const BIANCA_1 := ["Io qui ci salgo sempre all'indietro, così vedo le facce di quelli che salgono. Una volta ho sentito il muro respirare.", "Chi sale guardando la cima, arriva in cima. Chi non guarda, arriva da un'altra parte. Lo diceva la nonna. O un biscotto."]
const SCALA_NO := ["Siamo arrivati in cima guardando la cima. E in cima c'è un muro. Mi pare giusto, purtroppo.", "Ancora il muro. È una scala permalosa: non vuole che si sappia dove si va. E se salissimo… all'indietro?", "All'indietro! Dai le spalle alla cima e tieni premuto S. Io guardo dietro. Non ho gli occhi, ma guardo."]
const BUSSA := [
	["???", "Toc. Toc. Toc."],
	["???", "Chi è?"]]
const BUSSA_SI := [
	["???", "Nessuno. …Nessuno. Che bel nome. Entra, Nessuno. Ti aspettavano."]]
const BUSSA_NO := [
	["Diario", "FERMO! È così che ha preso Nico! Che ti ha scritto, nel Registro, quello con la tua brutta calligrafia? Non col tuo nome!"]]

# ---------- Atto terzo: sotto la scala
const CONCH_NOMI := [["Viola (conchiglia)", "Mi senti? Qui sopra è sparita la porta. Cioè: la scala c'è, il muro pure. Tu no. Dimmi che ci sei."], ["Tu", "Ci sono. Ci sono dei nomi, dappertutto. Migliaia."], ["Viola (conchiglia)", "Leggine qualcuno. A voce alta. Non so perché, ma credo che gli faccia piacere."]]
const NOMI_LETTI := [["Gemma", "Rideva con la mano davanti alla bocca."], ["Omero", "Perdeva sempre un guanto. Sempre il sinistro."], ["Selene", "Sapeva fischiare dentro le conchiglie."]]
const NOMI_SERA := ["Ada. Aveva paura del buio, e scendeva per prima.", "Baldo. Contava le stelle ad alta voce, sbagliando apposta.", "Celeste. Metteva il sale nel tè e giurava che era meglio.", "Dario. Imparò a leggere tardi e poi non smise più.", "Elvira. Salutava le statue. Una, dice, rispose.", "Furio. Gridava per dire grazie.", "Gemma. Rideva con la mano davanti alla bocca.", "Ines. Sapeva sempre dov'era il nord. E la dispensa.", "Lapo. Regalava bottoni.", "Nerina. Dormiva ovunque, tranne che nel letto.", "Omero. Un guanto solo, tutto l'inverno.", "Pia. Cantava stonata, benissimo.", "Selene. Fischiava dentro le conchiglie.", "Uma. Diceva «domani» e poi lo faceva oggi.", "Zeno. Aspettava tutti. Tutti, sempre."]
const CONCH_STATUE := [["Viola (conchiglia)", "Quinto dice che lì sotto le armature non sono decorative. Lo dice sottovoce, ma si vede che vorrebbe urlare."]]
const CONCH_SALTO := [["Viola (conchiglia)", "Che cosa vedi?"], ["Tu", "Un vuoto. E in fondo, un'altra porta."], ["Viola (conchiglia)", "Eudora dice: «Il ponte c'è solo per chi lo guarda con una luce sua.» Poi si è messa a piangere. Non sa perché."]]
const FILASTROCCA := "«Prima chi resta acceso per gli altri. Poi chi ascolta ciò che sta sotto. Poi chi non aspetta che smetta. Per ultimo, chi una Casa non ce l'ha.»"
const PORTA_1 := [
	["L'Ultima Porta", "Sei tornato. Allora un nome ce l'hai, adesso."],
	["Tu", "Ho sentito dire che ne raccogli."],
	["L'Ultima Porta", "Io li tengo al caldo. Fuori li dimenticate. Dammi il tuo, e ti restituisco il piccolo."],
	["Viola (conchiglia)", "Non farlo. Trova un altro modo. C'è sempre un altro modo, di solito più scomodo."],
	["Tu", "Il mio nome te lo dico. Ma non te lo do. È diverso: io resto qui a tenerlo."]]
static func porta_2(nome: String) -> Array: return [["Tu", "Mi chiamo %s." % nome], ["L'Ultima Porta", "%s. …Lo dici come se ci fossi dentro anche tu. Nessuno lo diceva più così." % nome], ["L'Ultima Porta", "Entra. Entra, e ridammi il silenzio, se sei capace."]]
const AURELIO_FASI := ["Non ho voce. Non ho voce. NON HO VOCE.", "Avevo una sorella. Aveva… aveva due tazze…", "Bussavo per farmi aprire. Non apriva nessuno. NESSUNO."]
const AURELIO_LETTERE := "Quando lo colpisci, gli cadono delle lettere. Sono sue. Raccoglile!"
const AURELIO_RUBA := "Ti ha tolto la parola %s! Usane un'altra, finché non torna!"
const CHIAMALO := [["Diario", "È in ginocchio. Non colpirlo. Le lettere sono tutte qui: non gli serve un incantesimo, gli serve che qualcuno lo chiami."], ["Tu", "Il tuo nome è…"]]
const CHIAMALO_NO := [["Primo Silente", "No. NO. Quello non sono io!"]]
const AURELIO_1 := [
	["Primo Silente", "…"],
	["Aurelio", "Au… re… lio. Aurelio. Oh. Era corto. Me lo ricordavo lunghissimo."],
	["Tu", "Preside Altomare?"],
	["Aurelio", "Lo ero. Poi sono stato una porta. Quarant'anni con la schiena contro il buio. Non lo consiglio, per la schiena."],
	["Aurelio", "Il Silenzio non è cattivo, sai. È fame. È tutti quelli che nessuno ha più chiamato. Bussano perché hanno freddo."],
	["Tu", "E Nico?"],
	["Aurelio", "Il piccolo è qui. Mi ha detto il suo nome prima ancora che glielo chiedessi. È una persona molto educata."]]
const NICO_3 := [
	"…Ehi. Ma è già mattina?",
	["Tu", "Quasi."],
	"Ho fatto un sogno stranissimo. C'era il mare, ma senza rumore. E uno mi chiamava, e mi chiamava, e non smetteva.",
	["Viola (conchiglia)", "NICO!"],
	"…Quella è Viola. Quella è Viola che dice il mio nome. Ditemi che non sto sognando ancora.",
	["Aurelio", "Una porta così non si chiude con un chiavistello, l'ho capito tardi. Le si tiene compagnia. Qualcuno che scenda, la sera, e legga due nomi ad alta voce."],
	["Tu", "Possiamo fare a turno."],
	["Aurelio", "A turno. Quarant'anni, e non mi era mai venuto in mente di chiedere aiuto. …Andiamo su? Credo di essere in ritardo per il tè."]]
const FESTA_1 := [
	"…",
	["Aurelio", "Hai i capelli bianchi, Dora."],
	"E tu hai quarant'anni di ritardo per il tè.",
	["Aurelio", "Hai tenuto due tazze."],
	"Non sapevo perché. …Adesso sì. Siediti, Aurelio. Si è raffreddato."]
static func festa_2(casa: String, nome: String) -> Array:
	return ["Ragazzi! Le lanterne. Una per uno, e ognuna ha un nome sopra. Stasera le leggiamo tutte: quelle di chi c'è e quelle di chi manca.",
		["Nico", "Viola? Io… ho preparato un discorso. Sono quattro parole."],
		["Viola", "L'ho letto. Era inciso su una colonna."],
		["Nico", "E… com'era?"],
		["Viola", "Un po' corto. Ma si capiva tutto."],
		"E ora i punti. Cinquanta a Viola, che ha pianto per qualcuno senza sapere chi. Cinquanta a Nico, per l'educazione, ma la prossima volta NON SI RISPONDE.",
		"E centocinquanta a %s, per %s, che quando il buio ha chiesto «chi è?» ha risposto «Nessuno». Il miglior scherzo degli ultimi tremila anni." % [casa, nome],
		["Livio", "…Applaudo solo perché ho freddo alle mani."],
		"La Coppa delle Lanterne va a %s! E adesso, per l'amor del cielo, qualcuno tagli quella torta." % casa]
const FINALE := ["Da quella sera, ad Astralba, una classe alla volta scende la scala che non porta da nessuna parte.", "Leggono i nomi ad alta voce. E da sotto, qualcuno, piano, risponde: «Presente».", "Fine del Libro Secondo"]
const FINALE_DIARIO := "C'è una pagina nuova, in fondo. Non l'ho scritta io, e nemmeno tu. Dice: «Le Isole Senza Nome un nome ce l'avevano. Venite a riprenderlo.» …È bagnata. Di mare."
const AURELIO := ["Quarant'anni di arretrati di compiti da correggere. Che meraviglia.", "Il soffitto l'ho fatto io, sai? Le stelle le ha scelte Dora.", "Ogni sera scendo a salutarli. Adesso rispondono."]
const EUDORA_DOPO := ["Due tazze. Tutte e due vuote, stavolta.", "Il Silenzio, a trovargli compagnia, è solo un po' di quiete.", "Se il mare ti chiama a sud, vai. Ma lascia scritto dove."]
const VIOLA := ["Nico mi ha regalato una colonna. Cioè: un pezzo. Tullio ancora non lo sa.", "Ho ritrovato la sciarpa. L'ho persa di nuovo. Vediamo chi la trova.", "Se avvicini la conchiglia all'orecchio, adesso, si sente ridere."]
const VIOLA_PRIMA := ["Il primo anno fa un sacco di rumore. Uno, soprattutto.", "Ho perso una sciarpa. Se la trovi… no, niente, lascia che la trovi qualcun altro."]

# ---------- la vita della scuola
const STUDENTI := ["La scala si è girata mentre ero a metà. Ora sono in ritardo in due posti.", "Le armature parlano tra loro, quando non c'è nessuno. Di ginocchia, credo.", "Hai visto le clessidre? Ne mancano pochi!", "Ortica ha assaggiato la mia pozione e ha detto «coraggioso». Non so a chi si riferisse.", "Il quadro con la sedia vuota mi mette tristezza. E non so perché.", "Se cadi dal secondo piano, il primo ti prende in giro.", "Ho contato le scale. Centoquarantuno. Ho ricontato. Centoquarantatré.", "Mia madre ha i capelli grigi. Ieri li aveva neri. Ieri per me.", "Fiammetta vende risposte ai compiti. Sono tutte sbagliate, ma costano poco.", "La Tramontana ha sorriso. È durato un attimo. Abbiamo avuto paura.", "Chi arriva ultimo a colazione trova solo il pane alle alghe.", "Un libro mi ha morso. Aveva ragione lui."]
const STUDENTI_FARO := ["Casa Faro lascia sempre una candela alla finestra. Anche di giorno. È una questione di principio."]
const STUDENTI_ABISSO := ["In sala comune nostra si sente il mare. Siamo in montagna. Nessuno fa domande."]
const STUDENTI_TEMPESTA := ["Da noi, in Casa Tempesta, si vota per alzata di fulmine."]
const FIAMMETTA := ["Non sono stata io. Qualunque cosa sia.", "Conosco un passaggio segreto. Te lo dico per tre monete. O per sentirmi importante.", "Ferruccio, di notte, canta. L'altro Ferruccio fa il controcanto."]
const BIANCA := ["Colleziono figurine dei Presidi. Ne ho undici uguali.", "I quadri ti seguono con gli occhi. Quello lì mi ha chiesto l'ora."]
const ORSO := ["Sono alto due metri e ho paura dei duelli. Non dirlo a nessuno. L'ho detto a tutti.", "Se vuoi, più tardi, proviamo insieme. Ma piano. Cioè: tu piano."]
const RITRATTI := ["«Ai miei tempi le scale stavano ferme per rispetto.»", "«Giovane, si sistemi il colletto. No. Peggio. Lasci stare.»", "«Io sono stata Preside per undici giorni. Un record.»", "«Shhh. Sto posando.»", "«Quel signore accanto a me russa. Da due secoli.»", "«Dicono che nel quadro grande ci fosse uno di famiglia Altomare. Chi lo dice? Non ricordo.»", "«Mi hanno dipinto col naso sbagliato. Il mio era peggio.»"]
const QUADRO_VUOTO := "Una sedia vuota, una candela accesa. La targa è graffiata: «Preside A……… Altomare». Sembra che qualcuno si sia appena alzato."
const QUADRO_PIENO := "Aurelio Altomare, seduto finalmente comodo. Sul tavolino, dipinte di fresco, due tazze."

const SILVANO_1 := ["Ah, il redivivo. Avrei da ridirti due parole su un compito di sette anni fa. Era in ritardo allora.", ["Tu", "Professore, l'altro compito… quello trasformato in rana?"], "Cinque rane. Il tema era lungo. Sono scappate per la scuola, e sulla schiena hanno ancora scritto lo svolgimento.", "Se me le riporti, trenta punti. E ti dico che voto avevi preso. Non toccarle con Ignis. NON toccarle con Ignis."]
const SILVANO_2 := ["Tutte e cinque! «Le maree e la memoria: il mare restituisce, ma con calma.» …Però.", "Avevi scritto questo, a undici anni. Ti avevo dato sei. Facciamo nove, va'. E trenta punti."]
const SILVANO := ["La Storia della Magia è piena di gente che diceva «tranquilli, ho fatto così mille volte».", "Se vuoi un'interrogazione, la chiedi. Se non la vuoi, la faccio lo stesso, ma dopo."]
const QUIZ := [
	["Chi custodiva il Sigillo della Vetta?", ["Cenerina, la dragonessa", "Fratello Anselmo", "Un gabbiano di nome Carlo"]],
	["Quante scale ha Astralba?", ["Centoquarantadue", "Novantanove", "Dipende dalla scala"]],
	["Che cosa fanno i Silenti?", ["Rubano i nomi", "Rubano le candele", "Cantano in coro"]],
	["Come si chiama la cavalla di Nonna Spiga?", ["Nuvola", "Tempesta", "Farina"]],
	["Con che cosa si gela l'acqua?", ["Gelum", "Pazienza", "Ventus, se è inverno"]],
	["Che cosa c'era sullo Scoglio di Nessuno?", ["Un faro spento da cent'anni", "Una scuola di sirene", "Niente, dice il nome stesso"]],
	["Chi fa le bacchette a Portolume?", ["Mastro Olmo", "Mastro Ciliegio", "Il Polpo Sapiente"]],
	["Come si tiene chiuso il Silenzio?", ["Tenendogli compagnia", "Con un lucchetto", "Urlando più forte"]]]

const KOFI_1 := ["Sono sette. Le ho contate. Sette lettere di mia madre, una per anno. Per me è passata una notte.", "Non riesco ad aprirle. Se ti siedi qui… me le leggi tu?"]
const KOFI_LETTERE := [
	"«Primo anno. Amore, dicono che la scuola è chiusa. Ti ho messo da parte le castagne. Torni per il raccolto, vero?»",
	"«Secondo anno. Sono venuta al cancello. Non si apre. Ti ho lasciato i guanti, quelli rossi. Spero che li abbia presi tu, e non una capra.»",
	"«Terzo anno. Tuo fratello ha imparato a leggere. Ha voluto scrivere lui: CIAO KOFI QUI C'È UN CANE.»",
	"«Quarto anno. Tutti mi dicono di smettere di scrivere. Io gli dico: se smetto, chi glielo racconta, del cane?»",
	"«Quinto anno. Il cane sta bene. È grasso. Come te da piccolo.»",
	"«Sesto anno. Stanotte ho sognato che dormivi. Solo questo: che dormivi, tranquillo, e che bastava aspettare.»",
	"«Settimo anno. Hanno riaperto il ponte. Non so se sei tu, quello che ho visto alla finestra. Ho salutato lo stesso. Salutavi anche tu.»"]
const KOFI_2 := ["…Era lei. Al cancello, l'altro ieri. Avevo pensato: chi è quella signora coi capelli bianchi che saluta?", "Domani vado a casa. A vedere quel cane. Grazie. Prendi: i guanti rossi. Mi stanno piccoli. Tengono caldo il cuore, dice mamma."]
const KOFI := ["Il cane si chiama Settimo. Indovina perché.", "Mamma dice che sei troppo magro. Non ti ha mai visto. Lo dice di tutti."]

const FIGURINE := [
	["Ermengarda la Prima", "Fondò la scuola perché non trovava dove appoggiare il cappello."],
	["Baldovino il Distratto", "Preside per tre anni prima di accorgersi che non era il bidello."],
	["Oliva Controvento", "Volò attorno al mondo. Al contrario. Per errore."],
	["Anacleto Due Volte", "Eletto due volte. La prima non aveva sentito."],
	["Costanza Paziente", "Aspettò trent'anni una risposta. Era «sì»."],
	["Ugo il Breve", "Undici giorni. Dieci e mezzo, secondo lui."],
	["Ginevra dei Calderoni", "Inventò la zuppa che si gira da sola. E la fuga dalla zuppa."],
	["Teodoro Senza Fretta", "Costruì centoquaranta scale. Alla centoquarantunesima si sedette."],
	["Isotta Voce Alta", "La sentirono fino alle Isole Senza Nome. Che allora un nome l'avevano."],
	["Lazzaro il Ritrovato", "Si perse nella biblioteca per un anno. Dice che si stava bene."],
	["Eudora Altomare", "In carica. Prepara sempre due tazze di tè. Non chiedete."],
	["Aurelio Altomare", "La figurina è scolorita: si vede solo una sedia. Ma il nome, sul retro, è ancora leggibile."]]

const DUELLANTI := [
	{"id": "bianca", "nome": "Bianca", "mod": "st_f2", "frase": "Piano, eh? Ho gli occhiali. Cioè, non li ho. È quello il problema.", "fine": "Ho visto due di te. Ho mirato a quello di mezzo."},
	{"id": "kofi", "nome": "Kofi", "mod": "kofi", "frase": "Prometto di non piangere. Tu promettimi di non dirlo.", "fine": "Bel colpo. Mi si è slacciata una scarpa e pure l'orgoglio."},
	{"id": "orso", "nome": "Orso", "mod": "orso", "frase": "Ho paura. Tantissima. Quindi colpirò fortissimo. Scusa. Scusa già da ora.", "fine": "È finito? …È finito! E sono vivo! Rifacciamolo! No. Forse. Sì!"},
	{"id": "tommaso", "nome": "Tommaso, prefetto", "mod": "tommaso", "frase": "Articolo dodici: si saluta. Articolo tredici: si perde con eleganza. Ti lascio il tredici.", "fine": "Applico l'articolo tredici."},
	{"id": "livio", "nome": "Livio Corvara", "mod": "livio", "frase": "Stavolta ho cucito le maniche.", "fine": "Va bene. Va bene! Sei bravo. Ecco. L'ho detto davanti a testimoni."},
	{"id": "nives", "nome": "Maestra Tramontana", "mod": "nives", "frase": "Vediamo che cosa ho insegnato.", "fine": "…In trent'anni, è la prima volta che mi siedo per terra. Comodo. Cinquanta punti."}]

const VOTI := ["Rospo", "Decoroso", "Buono", "Splendido"]
