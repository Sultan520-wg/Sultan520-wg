// ---------- Les 2: functies ----------
fun begroet(naam: String?): String = "Hoi " + (naam ?: "onbekende")

fun totaal(aantal: Int, prijs: Double = 1.0): Double = aantal * prijs

fun label(aantal: Int): String = when (aantal) {
    0 -> "leeg"
    in 1..4 -> "weinig"
    else -> "veel"
}

// ---------- Les 3: classes ----------
data class Item(
    val id: Long,
    val naam: String,
    val aantal: Int = 1,
    val gekocht: Boolean = false,
) {
    fun omschrijving(): String = "${aantal}x $naam"
}

interface ItemOpslag {
    fun alle(): List<Item>
    fun voegToe(naam: String): Item
    fun verwijder(id: Long)
}

class GeheugenOpslag : ItemOpslag {
    private val items = mutableListOf<Item>()
    private var volgendId = 1L

    override fun alle(): List<Item> = items

    override fun voegToe(naam: String): Item {
        val item = Item(volgendId++, naam)
        items.add(item)
        return item
    }

    override fun verwijder(id: Long) {
        items.removeAll { it.id == id }
    }
}

fun main() {
    // ---------- Les 1: val en string template ----------
    val product = "melk"
    val aantal = 2
    val prijs = 1.19
    println("$aantal x $product = € ${aantal * prijs}")

    // ---------- Les 2 ----------
    // 1. null
    println(begroet("Sanne"))
    println(begroet(null))

    // 2. functie met named argument
    println(totaal(3, prijs = 2.5))

    // 3. when
    println(label(0))   // leeg
    println(label(3))   // weinig
    println(label(7))   // veel

    // 4. List
    val lijst = mutableListOf("melk", "brood")
    lijst.add("kaas")
    for (p in lijst) {
        println(p)
    }

    // 5. Map
    val prijzen = mapOf("melk" to 1.19, "brood" to 2.49)
    println(prijzen["kaas"] ?: 0.0)

    // 6. filter + map
    val lang = lijst
        .filter { it.length > 4 }
        .map { it.uppercase() }
    println(lang)   // [BROOD]

    // ---------- Les 3 ----------
    val opslag = GeheugenOpslag()
    opslag.voegToe("melk")
    opslag.voegToe("brood")
    opslag.voegToe("kaas")
    opslag.verwijder(2)   // verwijdert brood
    for (item in opslag.alle()) {
        println(item.omschrijving())
    }

    // copy(): maak een kopie met een ander aantal
    val melk = opslag.alle().first()
    val meerMelk = melk.copy(aantal = melk.aantal + 1)
    println(meerMelk.omschrijving())   // 2x melk
    println(melk == meerMelk)          // false, het aantal is anders
}