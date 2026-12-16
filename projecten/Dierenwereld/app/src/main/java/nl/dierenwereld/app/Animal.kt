package nl.dierenwereld.app

import androidx.annotation.DrawableRes

data class Animal(
    val name: String,
    @DrawableRes val imageRes: Int,
    val summary: String,
    val description: String,
    val scientificName: String,
    val habitat: String,
    val lifespan: String,
    val food: String,
    val traits: List<String>,
    val endangered: String,
    val population: String,
    val about: List<String>
)

val initialAnimals = listOf(
    Animal(
        name = "Leeuw",
        imageRes = R.drawable.animal_lion,
        summary = "De koning van de savanne.",
        description = "Leeuwen leven in groepen die troepen worden genoemd. Het zijn grote katachtigen en ze leven vooral op de Afrikaanse savanne.",
        scientificName = "Panthera leo",
        habitat = "Afrika en een klein gebied in India",
        lifespan = "10-14 jaar in het wild, tot 20 jaar in gevangenschap",
        food = "Antilopen, zebra's, buffels en andere grote dieren",
        traits = listOf(
            "Wordt de koning van de savanne genoemd.",
            "Leeft in groepen die troepen worden genoemd.",
            "Mannetjes hebben een grote manen."
        ),
        endangered = "Niet direct met uitsterven bedreigd, maar de populatie neemt af.",
        population = "Ongeveer 20.000 tot 25.000 leeuwen.",
        about = listOf(
            "De leeuw is een van de bekendste roofdieren ter wereld en wordt vaak de koning van de savanne genoemd. Leeuwen leven voornamelijk in de uitgestrekte graslanden van Afrika, waar zij als toppredatoren een belangrijke rol spelen in het ecosysteem. In tegenstelling tot de meeste katachtigen leven leeuwen in groepen, ook wel troepen genoemd. Een troep bestaat meestal uit meerdere vrouwtjes, hun welpen en enkele mannetjes.",
            "Leeuwen jagen meestal op grote dieren zoals zebra's, gnoes en antilopen. De vrouwtjes doen het grootste deel van de jacht, terwijl de mannetjes het territorium beschermen tegen andere roofdieren en rivaliserende leeuwen. Dankzij hun kracht, snelheid en samenwerking zijn ze zeer succesvolle jagers.",
            "Ondanks hun indrukwekkende status worden leeuwen bedreigd door verlies van leefgebied en conflicten met mensen. Beschermingsprogramma's helpen om de populatie op peil te houden, zodat toekomstige generaties deze bijzondere dieren kunnen blijven bewonderen."
        )
    ),
    Animal(
        name = "Olifant",
        imageRes = R.drawable.animal_elephant,
        summary = "Groot, slim en met een lange slurf.",
        description = "Olifanten zijn de grootste landdieren. Met hun slurf kunnen ze ruiken, drinken, eten en elkaar begroeten.",
        scientificName = "Loxodonta africana",
        habitat = "Afrika en Azië",
        lifespan = "60-70 jaar",
        food = "Gras, bladeren, schors en fruit",
        traits = listOf(
            "Grootste landdier ter wereld.",
            "Gebruikt de slurf om te eten en drinken.",
            "Zeer intelligent dier."
        ),
        endangered = "Ja.",
        population = "Ongeveer 415.000 Afrikaanse olifanten.",
        about = listOf(
            "De olifant is het grootste landdier dat tegenwoordig op aarde leeft. Met zijn enorme lichaam, grote oren en lange slurf is hij gemakkelijk te herkennen. De slurf bevat duizenden spieren en wordt gebruikt om voedsel op te pakken, te drinken, gevaren waar te nemen en met andere olifanten te communiceren.",
            "Olifanten leven in hechte familiegroepen die worden geleid door een ervaren vrouwtje, de matriarch. Deze groepen werken samen om voedsel en water te vinden en beschermen jonge olifanten tegen gevaar. Ze staan bekend om hun sterke geheugen en hun vermogen om problemen op te lossen.",
            "Helaas worden olifanten bedreigd door stroperij voor ivoor en door het verlies van leefgebied. Veel natuurorganisaties werken daarom aan de bescherming van deze indrukwekkende dieren en hun leefomgeving."
        )
    ),
    Animal(
        name = "Giraffe",
        imageRes = R.drawable.animal_giraffe,
        summary = "Het hoogste dier op het land.",
        description = "Giraffen hebben een lange nek waarmee ze blaadjes hoog in bomen kunnen eten. Elk dier heeft een eigen patroon van vlekken.",
        scientificName = "Giraffa camelopardalis",
        habitat = "Afrikaanse savannes",
        lifespan = "20-25 jaar",
        food = "Bladeren van bomen, vooral acacia's",
        traits = listOf(
            "Hoogste dier op aarde.",
            "Lange nek en lange poten.",
            "Kan bladeren bereiken waar andere dieren niet bij kunnen."
        ),
        endangered = "Sommige soorten zijn bedreigd.",
        population = "Ongeveer 117.000 giraffen.",
        about = listOf(
            "De giraf is het hoogste landdier ter wereld en kan meer dan vijf meter hoog worden. Dankzij zijn lange nek kan hij bladeren eten van bomen die voor de meeste andere dieren onbereikbaar zijn. Hierdoor heeft de giraf minder concurrentie bij het zoeken naar voedsel.",
            "Giraffen leven voornamelijk in de Afrikaanse savanne en brengen een groot deel van hun dag door met eten. Ze hebben een opvallend gevlekt patroon op hun vacht. Net als menselijke vingerafdrukken is dit patroon uniek voor iedere giraf.",
            "Hoewel giraffen vaak rustig lijken, kunnen ze zich goed verdedigen. Met hun krachtige achterpoten kunnen ze gevaarlijke trappen uitdelen aan roofdieren zoals leeuwen. Door ontbossing en verlies van leefgebied zijn sommige giraffensoorten tegenwoordig kwetsbaar."
        )
    ),
    Animal(
        name = "Aap",
        imageRes = R.drawable.animal_monkey,
        summary = "Nieuwsgierig en vaak heel beweeglijk.",
        description = "Chimpansees zijn slimme mensapen die gereedschappen gebruiken en in sociale groepen leven.",
        scientificName = "Pan troglodytes",
        habitat = "Regenwouden in Afrika",
        lifespan = "40-50 jaar",
        food = "Fruit, bladeren, insecten en noten",
        traits = listOf(
            "Zeer intelligent.",
            "Gebruikt gereedschappen.",
            "Leeft in groepen."
        ),
        endangered = "Ja.",
        population = "170.000 tot 300.000 chimpansees.",
        about = listOf(
            "Chimpansees behoren tot de slimste dieren op aarde. Ze delen een groot deel van hun DNA met mensen en vertonen daarom veel vergelijkbaar gedrag. Chimpansees kunnen eenvoudige gereedschappen maken en gebruiken, bijvoorbeeld takjes om termieten uit hun nesten te halen.",
            "Deze dieren leven in sociale groepen waarin samenwerking erg belangrijk is. Ze communiceren met geluiden, gebaren en gezichtsuitdrukkingen. Jonge chimpansees blijven jarenlang bij hun moeder om belangrijke vaardigheden te leren.",
            "Door ontbossing, jacht en menselijke activiteiten is de chimpansee in veel gebieden achteruitgegaan. Bescherming van regenwouden is daarom essentieel voor hun voortbestaan."
        )
    ),
    Animal(
        name = "Tijger",
        imageRes = R.drawable.animal_tiger,
        summary = "Een sterke kat met zwarte strepen.",
        description = "Tijgers zijn sterke, stille jagers die meestal alleen leven en herkenbaar zijn aan hun zwarte strepen.",
        scientificName = "Panthera tigris",
        habitat = "Azië",
        lifespan = "15-20 jaar",
        food = "Herten, wilde zwijnen en andere zoogdieren",
        traits = listOf(
            "Grootste katachtige ter wereld.",
            "Heeft unieke zwarte strepen.",
            "Sterke en stille jager."
        ),
        endangered = "Ja, sterk bedreigd.",
        population = "Ongeveer 5.500 tijgers.",
        about = listOf(
            "De tijger is een krachtig roofdier dat bekendstaat om zijn oranje vacht met zwarte strepen. Geen enkele tijger heeft precies hetzelfde patroon, waardoor iedere tijger uniek is. Tijgers leven meestal alleen en patrouilleren grote gebieden op zoek naar voedsel.",
            "Dankzij hun uitstekende gehoor, zicht en kracht zijn tijgers efficiënte jagers. Ze besluipen hun prooi geruisloos voordat ze aanvallen. Hoewel ze sterke zwemmers zijn, brengen ze het grootste deel van hun tijd door in bossen en graslanden.",
            "In het verleden kwamen tijgers veel vaker voor, maar door stroperij en verlies van leefgebied is hun aantal sterk afgenomen. Dankzij internationale beschermingsprojecten stijgt de populatie langzaam weer."
        )
    ),
    Animal(
        name = "Panda",
        imageRes = R.drawable.animal_panda,
        summary = "Een zwart-witte bamboe-eter.",
        description = "Reuzenpanda's leven in de bamboebossen van China en besteden een groot deel van de dag aan eten.",
        scientificName = "Ailuropoda melanoleuca",
        habitat = "China",
        lifespan = "20-30 jaar",
        food = "Vooral bamboe",
        traits = listOf(
            "Zwart-witte vacht.",
            "Rustig karakter.",
            "Besteedt veel tijd aan eten."
        ),
        endangered = "Niet meer ernstig bedreigd.",
        population = "Ongeveer 1.900 panda's.",
        about = listOf(
            "De reuzenpanda is een van de meest geliefde dieren ter wereld. Hij leeft in de bamboebossen van China en brengt het grootste deel van de dag door met eten. Hoewel panda's tot de roofdieren behoren, bestaat hun dieet bijna volledig uit bamboe.",
            "Een volwassen panda kan tientallen kilo's bamboe per dag eten om voldoende energie binnen te krijgen. Panda's leven meestal alleen en zoeken alleen gezelschap tijdens de paartijd.",
            "Door jarenlange bescherming en natuurbehoud is de situatie van de panda sterk verbeterd. Waar de soort vroeger ernstig bedreigd was, is de populatie inmiddels stabieler geworden."
        )
    ),
    Animal(
        name = "Vos",
        imageRes = R.drawable.animal_fox,
        summary = "Slim, snel en met een mooie pluimstaart.",
        description = "Vossen zijn slimme, aanpasbare dieren die in uiteenlopende gebieden kunnen leven.",
        scientificName = "Vulpes vulpes",
        habitat = "Europa, Azië, Noord-Amerika en delen van Afrika",
        lifespan = "3-5 jaar in het wild",
        food = "Muizen, konijnen, vogels, fruit en insecten",
        traits = listOf(
            "Slim en zeer aanpasbaar.",
            "Heeft een pluimstaart.",
            "Komt ook voor in steden."
        ),
        endangered = "Niet bedreigd.",
        population = "Enkele miljoenen vossen wereldwijd.",
        about = listOf(
            "De vos is een middelgroot roofdier dat bekendstaat om zijn intelligentie en aanpassingsvermogen. Vossen kunnen leven in bossen, graslanden, bergen en zelfs drukke steden. Daardoor behoren ze tot de succesvolste wilde dieren ter wereld.",
            "Met hun scherpe gehoor kunnen vossen kleine prooidieren horen bewegen onder het gras. Ze jagen vooral op muizen, konijnen en vogels, maar eten ook fruit en insecten wanneer dat nodig is. Hun gevarieerde dieet helpt hen te overleven in verschillende omgevingen.",
            "Dankzij hun slimheid en flexibiliteit hebben vossen weinig moeite om zich aan te passen aan veranderingen. Daarom worden ze momenteel niet als bedreigde diersoort beschouwd."
        )
    ),
    Animal(
        name = "Dolfijn",
        imageRes = R.drawable.animal_dolphin,
        summary = "Een sociaal en speels zeedier.",
        description = "Dolfijnen zijn intelligente zeedieren die met geluiden communiceren en echolocatie gebruiken.",
        scientificName = "Delphinidae",
        habitat = "Oceanen en zeeën wereldwijd",
        lifespan = "20-50 jaar",
        food = "Vis, inktvis en kleine zeedieren",
        traits = listOf(
            "Zeer intelligent.",
            "Leeft in groepen.",
            "Communiceert met geluiden."
        ),
        endangered = "Sommige soorten wel.",
        population = "Meer dan 6 miljoen dolfijnen wereldwijd.",
        about = listOf(
            "Dolfijnen behoren tot de intelligentste dieren in de oceaan. Ze leven in groepen en werken samen bij het zoeken naar voedsel en het beschermen van de groep. Door middel van klik- en fluitgeluiden communiceren ze met elkaar over grote afstanden.",
            "Een bijzondere eigenschap van dolfijnen is echolocatie. Hierbij sturen ze geluidsgolven uit die terugkaatsen tegen objecten. Op die manier kunnen ze zelfs in donker of troebel water navigeren en prooien vinden.",
            "Hoewel veel dolfijnsoorten nog in grote aantallen voorkomen, worden sommige soorten bedreigd door vervuiling, klimaatverandering en visnetten. Daarom zijn beschermde zeegebieden belangrijk voor hun toekomst."
        )
    )
)
