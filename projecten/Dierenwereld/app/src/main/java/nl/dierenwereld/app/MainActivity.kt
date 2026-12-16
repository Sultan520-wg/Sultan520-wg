package nl.dierenwereld.app

import android.app.Application
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.compose.runtime.collectAsState
import coil.compose.rememberAsyncImagePainter
import java.util.Locale

private val PageBackground = Color(0xFFF7F7F2)
private val Ink = Color(0xFF24352E)
private val Muted = Color(0xFF6B7971)
private val Green = Color(0xFF346B4A)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val preferences = getSharedPreferences("dierenwereld", MODE_PRIVATE)
        val savedLanguage = AppLanguage.fromCode(preferences.getString("language", "nl"))
        setContent {
            MaterialTheme(
                colorScheme = lightColorScheme(
                    primary = Green,
                    onPrimary = Color.White,
                    background = PageBackground,
                    onBackground = Ink,
                    surface = Color.White,
                    onSurface = Ink
                )
            ) {
                DierenwereldApp(
                    initialLanguage = savedLanguage,
                    onLanguageChanged = { language ->
                        preferences.edit().putString("language", language.code).apply()
                    }
                )
            }
        }
    }
}

@Composable
@OptIn(ExperimentalMaterial3Api::class)
private fun DierenwereldApp(
    initialLanguage: AppLanguage,
    onLanguageChanged: (AppLanguage) -> Unit
) {
    val context = LocalContext.current
    val animalViewModel: AnimalViewModel = viewModel(
        factory = remember(context) {
            AnimalViewModel.Factory(context.applicationContext as Application)
        }
    )
    val animals by animalViewModel.animals.collectAsState()
    var searchText by rememberSaveable { mutableStateOf("") }
    var selectedAnimal by remember { mutableStateOf<AnimalEntity?>(null) }
    var editingAnimal by remember { mutableStateOf<AnimalEntity?>(null) }
    var creatingAnimal by rememberSaveable { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }
    var language by rememberSaveable { mutableStateOf(initialLanguage) }
    var languageMenuExpanded by remember { mutableStateOf(false) }
    val strings = language.strings()
    val showingForm = creatingAnimal || editingAnimal != null

    BackHandler(enabled = selectedAnimal != null || showingForm) {
        if (showingForm) {
            creatingAnimal = false
            editingAnimal = null
        } else {
            selectedAnimal = null
        }
    }

    androidx.compose.runtime.CompositionLocalProvider(
        LocalLayoutDirection provides if (language == AppLanguage.ARABIC) {
            LayoutDirection.Rtl
        } else {
            LayoutDirection.Ltr
        }
    ) {
        Scaffold(
            containerColor = PageBackground,
            topBar = {
                TopAppBar(
                    title = { Text(strings.appName, fontWeight = FontWeight.Bold) },
                    navigationIcon = {
                        if (selectedAnimal != null || showingForm) {
                            IconButton(onClick = {
                                if (showingForm) {
                                    creatingAnimal = false
                                    editingAnimal = null
                                } else {
                                    selectedAnimal = null
                                }
                            }) {
                                Text("←", fontSize = 24.sp, color = Green)
                            }
                        }
                    },
                    actions = {
                        if (!showingForm && selectedAnimal == null) {
                            TextButton(onClick = {
                                editingAnimal = null
                                creatingAnimal = true
                            }) {
                                Text("+ Dier")
                            }
                        }
                        Box {
                            TextButton(onClick = { languageMenuExpanded = true }) {
                                Text("🌐 ${language.code.uppercase()}")
                            }
                            DropdownMenu(
                                expanded = languageMenuExpanded,
                                onDismissRequest = { languageMenuExpanded = false }
                            ) {
                                AppLanguage.entries.forEach { option ->
                                    DropdownMenuItem(
                                        text = { Text(option.nativeName) },
                                        onClick = {
                                            language = option
                                            onLanguageChanged(option)
                                            languageMenuExpanded = false
                                        }
                                    )
                                }
                            }
                        }
                    }
                )
            }
        ) { innerPadding ->
            when {
                showingForm -> AnimalFormScreen(
                    animal = editingAnimal,
                    onSave = { updatedAnimal ->
                        if (editingAnimal == null) {
                            animalViewModel.addAnimal(updatedAnimal)
                        } else {
                            animalViewModel.updateAnimal(updatedAnimal)
                            selectedAnimal = updatedAnimal
                        }
                        creatingAnimal = false
                        editingAnimal = null
                    },
                    modifier = Modifier.padding(innerPadding)
                )
                selectedAnimal == null -> AnimalListScreen(
                    animals = animals,
                    searchText = searchText,
                    onSearchTextChange = { searchText = it },
                    onAnimalSelected = { selectedAnimal = it },
                    language = language,
                    strings = strings,
                    modifier = Modifier.padding(innerPadding)
                )
                else -> AnimalDetailScreen(
                    animal = selectedAnimal!!,
                    otherAnimals = animals.filter { it.id != selectedAnimal!!.id },
                    language = language,
                    strings = strings,
                    onAnimalSelected = { selectedAnimal = it },
                    onEdit = {
                        editingAnimal = selectedAnimal
                        creatingAnimal = false
                    },
                    onDelete = { confirmDelete = true },
                    modifier = Modifier.padding(innerPadding)
                )
            }
        }
    }

    if (confirmDelete && selectedAnimal != null) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text("Dier verwijderen?") },
            text = { Text("Weet je zeker dat je ${selectedAnimal!!.name} wilt verwijderen?") },
            confirmButton = {
                TextButton(onClick = {
                    animalViewModel.deleteAnimal(selectedAnimal!!)
                    selectedAnimal = null
                    confirmDelete = false
                }) {
                    Text("Verwijderen")
                }
            },
            dismissButton = {
                TextButton(onClick = { confirmDelete = false }) {
                    Text("Annuleren")
                }
            }
        )
    }
}

@Composable
private fun AnimalListScreen(
    animals: List<AnimalEntity>,
    searchText: String,
    onSearchTextChange: (String) -> Unit,
    onAnimalSelected: (AnimalEntity) -> Unit,
    language: AppLanguage,
    strings: AppStrings,
    modifier: Modifier = Modifier
) {
    val query = searchText.trim().lowercase(Locale.ROOT)
    val filteredAnimals = animals.filter { animal ->
        val translated = animal.translation(language)
        listOf(translated.name, translated.summary, translated.description)
            .any { it.lowercase(Locale.ROOT).contains(query) }
    }

    Column(modifier = modifier.fillMaxSize()) {
        Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 16.dp)) {
            Text(
                strings.eyebrow,
                color = Green,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                letterSpacing = 1.5.sp
            )
            Spacer(Modifier.height(8.dp))
            Text(strings.welcome, fontSize = 27.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(8.dp))
            Text(strings.introduction, color = Muted, style = MaterialTheme.typography.bodyLarge)
            Spacer(Modifier.height(18.dp))
            OutlinedTextField(
                value = searchText,
                onValueChange = onSearchTextChange,
                modifier = Modifier.fillMaxWidth(),
                label = { Text(strings.searchLabel) },
                placeholder = { Text(strings.searchPlaceholder) },
                singleLine = true,
                shape = RoundedCornerShape(14.dp)
            )
        }

        if (filteredAnimals.isEmpty()) {
            Text(
                strings.noResults,
                modifier = Modifier.fillMaxWidth().padding(24.dp),
                color = Muted
            )
        } else {
            LazyVerticalGrid(
                columns = GridCells.Adaptive(minSize = 155.dp),
                modifier = Modifier.weight(1f),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                items(filteredAnimals, key = { it.id }) { animal ->
                    val translation = animal.translation(language)
                    Card(
                        onClick = { onAnimalSelected(animal) },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(18.dp),
                        colors = CardDefaults.cardColors(containerColor = Color.White)
                    ) {
                        Column {
                            AnimalPhoto(
                                animal = animal,
                                contentDescription = translation.name,
                                modifier = Modifier.fillMaxWidth().height(130.dp)
                            )
                            Column(modifier = Modifier.padding(13.dp)) {
                                Text(translation.name, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                                Spacer(Modifier.height(4.dp))
                                Text(
                                    translation.summary,
                                    color = Muted,
                                    style = MaterialTheme.typography.bodySmall
                                )
                                Spacer(Modifier.height(10.dp))
                                Text("${strings.readMore} →", color = Green, fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun AnimalDetailScreen(
    animal: AnimalEntity,
    otherAnimals: List<AnimalEntity>,
    language: AppLanguage,
    strings: AppStrings,
    onAnimalSelected: (AnimalEntity) -> Unit,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
    modifier: Modifier = Modifier
) {
    val translation = animal.translation(language)
    val facts = listOf(
        strings.scientificName to animal.scientificName,
        strings.habitat to translation.habitat,
        strings.lifespan to translation.lifespan,
        strings.food to translation.food,
        strings.population to translation.population
    ).filter { it.second.isNotBlank() }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 18.dp, vertical = 12.dp)
    ) {
        AnimalPhoto(
            animal = animal,
            contentDescription = translation.name,
            modifier = Modifier.fillMaxWidth().height(250.dp).clip(RoundedCornerShape(20.dp))
        )
        Spacer(Modifier.height(20.dp))
        Text(strings.detailEyebrow, color = Green, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(6.dp))
        Text(translation.name, fontSize = 30.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(4.dp))
        Text(translation.summary, color = Green, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(10.dp))
        Text(translation.description, color = Muted, style = MaterialTheme.typography.bodyLarge)
        Spacer(Modifier.height(16.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Button(onClick = onEdit) { Text("Bewerken") }
            TextButton(onClick = onDelete) { Text("Verwijderen") }
        }

        if (facts.isNotEmpty()) {
            Spacer(Modifier.height(12.dp))
            Text(strings.facts, fontSize = 21.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(10.dp))
            facts.chunked(2).forEach { rowFacts ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    rowFacts.forEach { (label, value) ->
                        FactCard(label, value, Modifier.weight(1f))
                    }
                    if (rowFacts.size == 1) Spacer(Modifier.weight(1f))
                }
                Spacer(Modifier.height(10.dp))
            }
        }

        if (translation.traits.isNotEmpty()) {
            DetailSection(title = strings.traits) {
                translation.traits.forEach { trait ->
                    Text("•  $trait", color = Muted, modifier = Modifier.padding(bottom = 6.dp))
                }
            }
        }
        if (translation.endangered.isNotBlank()) {
            DetailSection(title = strings.endangered) {
                Text(translation.endangered, color = Muted)
            }
        }
        if (translation.about.isNotEmpty()) {
            DetailSection(title = "${strings.moreAbout} ${translation.name}") {
                translation.about.forEach { paragraph ->
                    Text(paragraph, color = Muted, modifier = Modifier.padding(bottom = 12.dp))
                }
            }
        }
        if (otherAnimals.isNotEmpty()) {
            DetailSection(title = strings.otherAnimals) {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    items(otherAnimals, key = { it.id }) { otherAnimal ->
                        val otherTranslation = otherAnimal.translation(language)
                        Card(
                            onClick = { onAnimalSelected(otherAnimal) },
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(containerColor = Color.White)
                        ) {
                            Row(
                                modifier = Modifier.padding(10.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                AnimalPhoto(
                                    animal = otherAnimal,
                                    contentDescription = null,
                                    modifier = Modifier.size(42.dp).clip(RoundedCornerShape(8.dp))
                                )
                                Spacer(Modifier.width(8.dp))
                                Text(otherTranslation.name, fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }
                }
            }
        }
        Spacer(Modifier.height(16.dp))
    }
}

@Composable
private fun AnimalFormScreen(
    animal: AnimalEntity?,
    onSave: (AnimalEntity) -> Unit,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    var name by rememberSaveable(animal?.id) { mutableStateOf(animal?.name.orEmpty()) }
    var summary by rememberSaveable(animal?.id) { mutableStateOf(animal?.summary.orEmpty()) }
    var description by rememberSaveable(animal?.id) { mutableStateOf(animal?.description.orEmpty()) }
    var scientificName by rememberSaveable(animal?.id) {
        mutableStateOf(animal?.scientificName.orEmpty())
    }
    var habitat by rememberSaveable(animal?.id) { mutableStateOf(animal?.habitat.orEmpty()) }
    var lifespan by rememberSaveable(animal?.id) { mutableStateOf(animal?.lifespan.orEmpty()) }
    var food by rememberSaveable(animal?.id) { mutableStateOf(animal?.food.orEmpty()) }
    var endangered by rememberSaveable(animal?.id) { mutableStateOf(animal?.endangered.orEmpty()) }
    var population by rememberSaveable(animal?.id) { mutableStateOf(animal?.population.orEmpty()) }
    var photoUri by rememberSaveable(animal?.id) { mutableStateOf(animal?.photoUri) }
    val photoPicker = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        if (uri != null) {
            context.contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION
            )
            photoUri = uri.toString()
        }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .imePadding()
            .verticalScroll(rememberScrollState())
            .padding(20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            if (animal == null) "Dier toevoegen" else "Dier bewerken",
            fontSize = 25.sp,
            fontWeight = FontWeight.Bold
        )
        AnimalPhoto(
            animal = animal?.copy(photoUri = photoUri),
            contentDescription = name,
            modifier = Modifier.fillMaxWidth().height(200.dp).clip(RoundedCornerShape(18.dp))
        )
        TextButton(onClick = { photoPicker.launch(arrayOf("image/*")) }) {
            Text(if (photoUri == null) "Foto kiezen uit galerij" else "Andere foto kiezen")
        }
        Text(
            if (photoUri == null) "Nog geen foto gekozen."
            else "Foto gekozen. Dit voorbeeld wordt bij het dier opgeslagen.",
            color = if (photoUri == null) Muted else Green,
            style = MaterialTheme.typography.bodySmall
        )
        AnimalInput("Naam", name, { name = it }, singleLine = true)
        AnimalInput("Korte beschrijving", summary, { summary = it }, singleLine = true)
        AnimalInput("Beschrijving", description, { description = it }, minLines = 4)
        AnimalInput("Wetenschappelijke naam", scientificName, { scientificName = it }, singleLine = true)
        AnimalInput("Leefgebied", habitat, { habitat = it }, singleLine = true)
        AnimalInput("Levensverwachting", lifespan, { lifespan = it }, singleLine = true)
        AnimalInput("Voedsel", food, { food = it }, singleLine = true)
        AnimalInput("Bedreigingsstatus", endangered, { endangered = it }, singleLine = true)
        AnimalInput("Populatie", population, { population = it }, singleLine = true)
        Button(
            onClick = {
                val savedAnimal = (animal ?: AnimalEntity(name = name.trim())).copy(
                    name = name.trim(),
                    summary = summary.trim(),
                    description = description.trim(),
                    scientificName = scientificName.trim(),
                    habitat = habitat.trim(),
                    lifespan = lifespan.trim(),
                    food = food.trim(),
                    endangered = endangered.trim(),
                    population = population.trim(),
                    photoUri = photoUri,
                    customContent = true
                )
                onSave(savedAnimal)
            },
            enabled = name.isNotBlank(),
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("Opslaan")
        }
    }
}

@Composable
private fun AnimalInput(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    singleLine: Boolean = false,
    minLines: Int = 1
) {
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = Modifier.fillMaxWidth(),
        label = { Text(label) },
        singleLine = singleLine,
        minLines = minLines
    )
}

@Composable
private fun AnimalPhoto(
    animal: AnimalEntity?,
    contentDescription: String?,
    modifier: Modifier = Modifier
) {
    when {
        animal?.photoUri != null -> Image(
            painter = rememberAsyncImagePainter(animal.photoUri),
            contentDescription = contentDescription,
            modifier = modifier,
            contentScale = ContentScale.Crop
        )
        animal != null && animal.imageRes != 0 -> Image(
            painter = painterResource(animal.imageRes),
            contentDescription = contentDescription,
            modifier = modifier,
            contentScale = ContentScale.Crop
        )
        else -> Box(
            modifier = modifier.background(Color(0xFFE6ECE6)),
            contentAlignment = Alignment.Center
        ) {
            Text("🐾", fontSize = 44.sp)
        }
    }
}

private fun AnimalEntity.translation(language: AppLanguage): AnimalTranslation {
    val translated = toAnimal().localized(language)
    return if (customContent) {
        translated.copy(name = name, summary = summary, description = description)
    } else {
        translated
    }
}

@Composable
private fun FactCard(label: String, value: String, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(12.dp))
            .background(Color.White)
            .padding(12.dp)
    ) {
        Text(label, color = Muted, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(4.dp))
        Text(value, style = MaterialTheme.typography.bodyMedium)
    }
}

@Composable
private fun DetailSection(title: String, content: @Composable () -> Unit) {
    Column(modifier = Modifier.padding(top = 18.dp)) {
        Text(title, fontSize = 21.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(8.dp))
        content()
    }
}
