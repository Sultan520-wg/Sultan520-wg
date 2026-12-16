package nl.dierenwereld.app

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.TypeConverters

@Database(
    entities = [AnimalEntity::class, DatabaseMetadata::class],
    version = 1,
    exportSchema = false
)
@TypeConverters(AnimalConverters::class)
abstract class AnimalDatabase : RoomDatabase() {
    abstract fun animalDao(): AnimalDao

    companion object {
        @Volatile
        private var instance: AnimalDatabase? = null

        fun getDatabase(context: Context): AnimalDatabase =
            instance ?: synchronized(this) {
                instance ?: Room.databaseBuilder(
                    context.applicationContext,
                    AnimalDatabase::class.java,
                    "dierenwereld.db"
                ).build().also { instance = it }
            }
    }
}
