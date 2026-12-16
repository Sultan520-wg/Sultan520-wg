package nl.dierenwereld.app

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.PrimaryKey
import androidx.room.TypeConverter
import org.json.JSONArray

@Entity(tableName = "animals")
data class AnimalEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0,
    val name: String,
    val summary: String = "",
    val description: String = "",
    val scientificName: String = "",
    val habitat: String = "",
    val lifespan: String = "",
    val food: String = "",
    val traits: List<String> = emptyList(),
    val endangered: String = "",
    val population: String = "",
    val about: List<String> = emptyList(),
    val imageRes: Int = 0,
    val photoUri: String? = null,
    @ColumnInfo(defaultValue = "0")
    val customContent: Boolean = false
)

@Entity(tableName = "database_metadata")
data class DatabaseMetadata(
    @PrimaryKey val key: String,
    val value: Boolean
)

class AnimalConverters {
    @TypeConverter
    fun stringListToJson(value: List<String>): String =
        JSONArray().apply { value.forEach(::put) }.toString()

    @TypeConverter
    fun jsonToStringList(value: String): List<String> {
        val array = JSONArray(value)
        return List(array.length()) { index -> array.getString(index) }
    }
}

fun Animal.toEntity(): AnimalEntity = AnimalEntity(
    name = name,
    summary = summary,
    description = description,
    scientificName = scientificName,
    habitat = habitat,
    lifespan = lifespan,
    food = food,
    traits = traits,
    endangered = endangered,
    population = population,
    about = about,
    imageRes = imageRes
)

fun AnimalEntity.toAnimal(): Animal = Animal(
    name = name,
    imageRes = imageRes,
    summary = summary,
    description = description,
    scientificName = scientificName,
    habitat = habitat,
    lifespan = lifespan,
    food = food,
    traits = traits,
    endangered = endangered,
    population = population,
    about = about
)
