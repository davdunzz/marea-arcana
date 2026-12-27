extends RefCounted
## Le parole del mondo di tutti i giorni: chi risponde da dietro la porta, chi passa per strada, che cosa pensa il diario di chi fruga nei sacchi.

const VOCI := ["paesano1", "paesano2", "paesano3", "paesana1", "paesana2", "paesana3", "contadino", "contadina"]
# per ogni voce: tre di giorno, una di notte, una per chi insiste
const PORTE := {
	"paesano1": ["Chi è? No, aspetta, non me lo dire: non ho comprato niente e non compro niente.", "È aperto! Cioè, no. È un modo di dire.", "Un momento! Cerco l'altra scarpa!", "A quest'ora? O sei un gufo, o sei un guaio.", "Se bussi ancora, esco. E sono in pigiama."],
	"paesano2": ["Passa più tardi, ho il pane nel forno e una mano nel pane.", "Se è per il tetto, lo so. Se è per il gatto, non è mio.", "Avanti! …Ah, già, la porta è chiusa.", "Dormo! Cioè: dormivo!", "Tre volte! Nemmeno le tasse bussano tre volte."],
	"paesano3": ["Non c'è nessuno! E anche se ci fosse, direbbe che non c'è nessuno.", "Lascia pure fuori dalla porta. Qualunque cosa sia.", "Sei il mago? Dicono che porti fortuna. Allora bussa piano, che si rompe.", "Torna domani. O dopodomani. Dopodomani è meglio.", "Conosco un incantesimo anch'io: si chiama andarsene."],
	"paesana1": ["Arrivo! …No, non arrivo. Ho le mani nella farina.", "Se è la vicina: sì, te la ridò, quella pentola.", "Che bella bussata. Decisa ma educata.", "Sono in camicia da notte e armata di mestolo!", "Caro, alla terza bussata di solito ci si sposa."],
	"paesana2": ["Ssh! Il piccolo dorme. …Ecco, adesso non dorme più.", "Chi è? Ah, quello che accende le cose. Qui è già tutto acceso, grazie.", "La porta è viva, sai? È di quercia. Le fai il solletico.", "Il Silenzio, almeno, non bussava!", "Ho capito, ho capito! Tieni una moneta e va' a comprarti un amico."],
	"paesana3": ["Un attimo che metto giù il gatto. …Un attimo che riprendo il gatto.", "Se vendi lucerne, ne ho. Se le compri, anche.", "Entra pure dalla finestra, che la porta s'è gonfiata.", "Di notte apro solo a chi porta biscotti.", "Questa porta l'ha fatta mio nonno. Vuoi farla anche a pezzi?"],
	"contadino": ["Pulisciti i piedi! Anche se non entri.", "Sono nei campi! …Be', la mia testa è nei campi.", "Se cerchi la mucca, è lei che ha trovato me.", "Il gallo canta alle cinque. Tu canti prima. Vattene.", "Insisti come la gramigna. E la gramigna, almeno, non bussa."],
	"contadina": ["Chi bussa mangia, si dice qui. Ma oggi c'è zuppa di rape: ti conviene non bussare.", "Se sei il vento, hai imparato le buone maniere.", "Avanti, avanti! Dal retro. Davanti è tutto un disastro.", "Zitto, che svegli le galline! E le galline svegliano tutti.", "Guarda che il legno si consuma. E pure la pazienza."]}
const STRADA := {
	"paesano1": ["Hai visto le mura nuove? Ci hanno messo tutti un sasso. Il mio è quello storto.", "Da quando il ponte è aperto, qui non si trova più una sedia libera.", "Buongiorno! O quel che ne resta."],
	"paesano2": ["Tre case in una settimana! Se andiamo avanti così finiamo i nomi delle vie.", "Mio cugino sta a Borgosalice. Dice che là i lampioni si accendono da soli. Esagerato.", "Largo, largo, che ho fretta di non fare niente."],
	"paesano3": ["La campana suona le ore. Quali, non l'ha mai detto.", "Il pesce di oggi è così fresco che mi ha risposto male.", "Chi ha un nome ha anche un debito. Io ne ho tre. Di debiti."],
	"paesana1": ["Su con la schiena, che sembri una tegola.", "Se cerchi l'oste, segui la musica. Se cerchi me, hai già trovato.", "I bambini hanno ricominciato a giocare a nascondino. E si ritrovano, adesso."],
	"paesana2": ["Ho steso i panni e s'è alzato il vento. Sei stato tu?", "Che bell'aria, da quando la gente si ricorda le cose.", "Il municipio ha un orologio. Finalmente siamo in ritardo tutti insieme."],
	"paesana3": ["Le rape sono salite di prezzo. Le rape! Fanno le preziose.", "Non correre in discesa, che poi ti tocca salire.", "Ti ho visto volare, l'altro giorno. Avevi una scarpa slacciata."],
	"contadino": ["Pioverà. O no. Una delle due, l'azzecco sempre.", "Le mucche hanno un pascolo nuovo e nessuna gratitudine.", "Il grano ascolta. Perciò gli parlo solo bene del mugnaio."],
	"contadina": ["Le zucche, quest'anno, sono venute con un carattere terribile.", "Prendi una mela, se la trovi. Se non la trovi, l'ha presa mio marito.", "Qui si cammina piano, che la strada è ancora fresca."]}
const ORTO := {"contadino": "Ehi! Quella zucca aveva un nome!", "contadina": "L'orto non è un negozio! E se lo fosse, saresti in coda!", "paesano1": "Ti ho visto! Cioè: ho visto il cavolo che camminava.", "paesana1": "Mettila giù! …Vabbè, tienila. Ma salutala."}
const CAREZZE := {"cane": "Un cane. Ti guarda come se sapessi dove sta la salsiccia.", "mucca": "La mucca approva. Credo. È difficile dirlo, con le mucche.", "asino": "L'asino non ha cambiato idea su niente, ma adesso ti vuole bene.", "cavallo": "Il cavallo ti ha annusato la manica. Cercava biscotti. Ha trovato me."}
const FONTANA := ["Plop. Il desiderio è partito. Tempi di consegna: ignoti.", "Hai desiderato una cosa e poi ne hai pensata un'altra. Adesso arriva la seconda.", "La fontana restituisce il resto! Non succede mai.", "Una moneta in meno, un'idea in più. Ti senti più leggero: è il portafoglio."]
const FRUGA := ["Paglia. Altra paglia. Un calzino. Rimettilo dov'era.", "C'è un topo. Vi siete guardati. Avete deciso di non parlarne.", "Vuoto. Ma vuoto con cura, si vede che ci tengono.", "Una moneta! In fondo, sotto a tutto. Come sempre le monete."]
const PANCA := "Siediti. Il mondo va avanti lo stesso, te lo assicuro: ho le pagine che lo provano."
const CAMPANA := "Dong. Adesso tutti sanno che ore sono. Tranne noi."
const ROTTO := "Era una cassa. Adesso è legna. Io non ho visto niente."
## La carta: che cosa il diario sa di ogni posto
const POSTI := {
	"portolume": "Il porto delle lanterne. Più case che nomi, due tavoli liberi in taverna e un orologio che finalmente funziona.",
	"colledoro": "Il paese dei campi. Qui misurano il tempo in zucche e la distanza in sospiri.",
	"borgosalice": "Il paese dei maghi. Se una porta ti saluta, rispondi: è solo educazione.",
	"brinalba": "Le case sotto il monastero. D'inverno nevica. D'estate, per non perdere l'abitudine, pure.",
	"monastero": "Il monastero. I monaci hanno fatto voto di silenzio, ma non di gesti.",
	"astralba": "La scuola. Seicento gradini, novanta finestre e un professore che ti sta già aspettando.",
	"selva": "La Selva Sussurrante. Non lasciare il sentiero. Se il sentiero lascia te, fingi indifferenza.",
	"madre": "La Quercia Madre. Ha visto nascere l'isola e non ne è rimasta impressionata.",
	"cerchio": "I Monoliti. Nessuno sa chi li ha messi. Loro sì, ma sono pietre.",
	"fangombra": "La palude che ricorda. Tutto quello che ci cade dentro, prima o poi, torna a salutare.",
	"ambra": "La Valle d'Ambra, dove l'autunno si è trovato bene e ha deciso di restare.",
	"rovine": "Vetusta. Era una città. Adesso è un consiglio.",
	"lago": "Il Lago Specchio. Se il riflesso si muove prima di te, allontanati con garbo.",
	"isola1": "L'Isola del Pescatore. Il pescatore non c'è. L'isola sì.",
	"isola2": "L'Isola del Sonno. Ci si arriva svegli.",
	"isola3": "L'Isola Lunga. Il nome dice tutto e lo dice piano.",
	"fonte": "La Fonte Gelata. Bella, fredda, e con un pessimo carattere.",
	"faro": "Il faro. Da lassù si vede quanto manca.",
	"mulino": "Il mulino. Macina grano di giorno e pettegolezzi la sera.",
	"caccia": "Il campo dei cacciatori. Il fuoco è acceso, la zuppa è un'altra storia.",
	"drago": "La cima. Qualcosa ci ha dormito a lungo e non ha rifatto il letto.",
	"campo": "Un campo in mezzo alla neve. Chi ci dorme ha molta fiducia o molte coperte.",
	"naufragio": "Un relitto. Il mare prende in prestito e restituisce quando gli pare.",
	"strega": "La casa sulla palude. La strega è gentile. È la casa che morde.",
	"inizio": "Dove hai aperto gli occhi. Ci siamo conosciuti qui: fradici tutti e due, io di più.",
	"tobia": "La capanna di Tobia. L'unica porta dell'isola, e lui la tiene aperta.",
	"tempio": "Il tempio. Più vecchio delle domande che fa.",
	"rovi": "Il giardino di spine. Chi l'ha piantato non voleva visite.",
	"vento": "La rupe del vento. Tieni stretto il cappello. E me.",
	"rune": "Il cerchio di rune. Non pestarle: si offendono."}
const NOTE := {"acque": ["Acqua buona", "Bevi, o lancia una moneta."], "fuochi": ["Una pentola sul fuoco", "Tre verdure e hai una zuppa."], "campane": ["Una campana", "La corda è lì. Nessuno guarda."],
	"taverna": ["Taverna", "Si mangia, si ascolta, si paga."], "bottega": ["Bottega di Mastro Olmo", "Bacchette, e pareri non richiesti."], "emporio": ["Emporio", "Tutto quello che serve e parecchio che non serve."]}
