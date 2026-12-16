package nl.dierenwereld.app

import android.app.Application
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

class AnimalViewModel(private val repository: AnimalRepository) : ViewModel() {
    val animals = repository.animals.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5_000),
        initialValue = emptyList()
    )

    fun addAnimal(animal: AnimalEntity) {
        viewModelScope.launch { repository.addAnimal(animal) }
    }

    fun updateAnimal(animal: AnimalEntity) {
        viewModelScope.launch { repository.updateAnimal(animal) }
    }

    fun deleteAnimal(animal: AnimalEntity) {
        viewModelScope.launch { repository.deleteAnimal(animal) }
    }

    class Factory(application: Application) : ViewModelProvider.Factory {
        private val repository = AnimalRepository(
            AnimalDatabase.getDatabase(application).animalDao()
        )

        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            if (modelClass.isAssignableFrom(AnimalViewModel::class.java)) {
                return AnimalViewModel(repository) as T
            }
            throw IllegalArgumentException("Unknown ViewModel class: ${modelClass.name}")
        }
    }
}
