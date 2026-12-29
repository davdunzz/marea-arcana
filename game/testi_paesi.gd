extends RefCounted
## La gente dei quattro paesi nuovi: chi e', dove sta, che cosa dice quando passi. E le parole delle mappe del tesoro.
# id: [nome, paese, dx, dz, verso, tono, opzioni]
const GENTE := {
	"sarda": ["Nonna Sarda", "retequieta", -9, 54, 180, 1.0, {"gesto": "seduto"}],
	"tonno": ["Tonno", "retequieta", 25, 59, 200, 0.7, {}],
	"girandola": ["Mastra Girandola", "ventolana", 8, 9, 220, 1.15, {}],
	"pippo": ["Pippo", "ventolana", -9, 11, 120, 1.6, {"scala": 0.72}],
	"tizzo": ["Mastro Tizzo", "cenerbosco", 9, 10, 230, 0.75, {}],
	"ghianda": ["Nonna Ghianda", "cenerbosco", -9, 7, 100, 1.0, {}],
	"gnomone": ["Maestro Gnomone", "ultimalba", 5, 7, 215, 0.95, {}],
	"mattina": ["La piccola Mattina", "ultimalba", 88, -6, 90, 1.6, {"scala": 0.70}],
	"bussola": ["Nonno Bussola", "ultimalba", -21, 6, 100, 0.8, {"parla": true}]}
const FRASI := {
	"sarda": ["Il mare stamattina ha russato. Vuol dire bel tempo, o cattiva digestione.", "Ogni nodo è un pensiero. Questa rete pesa parecchio.", "Se una rete è fatta bene, il pesce ringrazia. Poi scappa. Ma ringrazia."],
	"tonno": ["Oggi quasi. Anche ieri quasi. Sono molto costante.", "I pesci mi conoscono per nome. Il soprannome me l'hanno dato loro.", "La pazienza ce l'ho. È il resto che manca."],
	"girandola": ["Il pane di Ventolana si alza da solo. È il posto.", "Tieniti il cappello. Se non hai un cappello, tieniti la testa.", "Ho cinque mulini e nessuna preferenza. …Il terzo. Non dirlo agli altri."],
	"pippo": ["Se corri abbastanza forte, il vento pensa che sei un aquilone!", "Io da grande faccio il vento.", "Il mio drago oggi non può giocare. Ha i compiti."],
	"tizzo": ["Non fischiare vicino ai fuochi: poi vogliono ballare.", "Ho le mani nere e la coscienza grigia chiara.", "Il fumo sale dritto. Buon segno. Oppure nessuno ci sta parlando."],
	"ghianda": ["Le foglie cadono sempre dalla parte dove guardi tu. Lo fanno apposta.", "Raccolgo ghiande da settant'anni. Ne ho perse solo due. Quelle sono la foresta.", "Un albero non ha mai fretta e arriva sempre più in alto di te."],
	"gnomone": ["Sono le ora. Preciso preciso.", "L'ombra non mente mai. Al massimo si allunga un po', la sera.", "Il sole nasce qui. Altrove lo ricevono di seconda mano."],
	"mattina": ["Ssh, che la mia mamma dorme.", "Hai visto se il sole ha risposto? Niente? Avrà da fare.", "Le conchiglie sono le orecchie del mare. Per questo gli parlo piano."],
	"bussola": ["Le mie mappe sono tutte vere. Alcune sono solo in anticipo.", "La X segna il punto. Il problema è sempre la strada fra te e la X.", "Ho cercato tesori per cinquant'anni. Ne ho trovati tanti. Le mappe le vendo perché la schiena ha detto basta."]}
const TITOLI := {"Retequieta": "Il paese che aspetta la marea", "Ventolana": "Cinque mulini sul filo del vento", "Cenerbosco": "Dove il fuoco dorme sottoterra", "Ultimalba": "Il primo sole, prima di tutti"}
const POSTI := {
	"retequieta": "Il paese dei pescatori. Case bianche, imposte azzurre e una quantità imbarazzante di storie su pesci mai visti.",
	"ventolana": "Cinque mulini su un colle. Il bucato, qui, asciuga prima di essere steso.",
	"cenerbosco": "Boscaioli e carbonai attorno a una quercia. Parlano poco, e il fumo parla per loro.",
	"ultimalba": "Il paese più a est. Il sole passa di qui per primo e, dicono, si trattiene volentieri."}
const MAPPA := ["Una mappa. L'inchiostro è vecchio, la X è fresca: qualcuno ci teneva.", "Fresca di polvere. Dice: «dieci passi dal sasso». Quale sasso, non lo dice.", "Questa è disegnata sul retro di una ricetta. La ricetta sembra più pericolosa."]
const SCAVO := ["Terra. Altra terra. …Legno!", "Un forziere. E un biglietto: «se leggi questo, corri».", "Qualcuno l'ha seppellito con cura. E con rimorso."]
const GUARDIE := "Non eri l'unico a cercarlo. Gli altri, però, non hanno mai smesso."
