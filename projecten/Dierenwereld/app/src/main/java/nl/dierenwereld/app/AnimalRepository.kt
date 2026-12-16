package nl.dierenwereld.app

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.launch

class AnimalRepository(private val animalDao: AnimalDao) {
    val animals: Flow<List<AnimalEntity>> = animalDao.observeAnimals()

    private val initializationScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    init {
        initializationScope.launch {
            if (!animalDao.isSeeded()) {
                if (animalDao.countAnimals() == 0) {
                    animalDao.insertAll(initialAnimals.map(Animal::toEntity))
                }
                animalDao.saveMetadata(DatabaseMetadata(key = "animals_seeded", value = true))
            }
        }
    }

    suspend fun addAnimal(animal: AnimalEntity) {
        animalDao.insert(animal)
    }

    suspend fun updateAnimal(animal: AnimalEntity) {
        animalDao.update(animal)
    }

    suspend fun deleteAnimal(animal: AnimalEntity) {
        animalDao.delete(animal)
    }
}
