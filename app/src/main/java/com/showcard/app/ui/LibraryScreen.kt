package com.showcard.app.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Category
import androidx.compose.material.icons.filled.Folder
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Book
import androidx.compose.material.icons.filled.Favorite
import kotlinx.coroutines.launch
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.text.style.TextAlign
import com.showcard.app.model.CardData
import com.showcard.app.model.Category
import dev.chrisbanes.haze.HazeState
import dev.chrisbanes.haze.hazeSource
import dev.chrisbanes.haze.hazeEffect
import dev.chrisbanes.haze.HazeStyle
import dev.chrisbanes.haze.HazeTint

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LibraryScreen(
    vm: MainViewModel,
    onBack: () -> Unit,
    onEditCard: (CardData) -> Unit
) {
    val allCards by vm.libraryCards.collectAsState()
    val customCategories by vm.categories.collectAsState()
    
    var showCategoryManager by remember { mutableStateOf(false) }
    var categoryToDelete by remember { mutableStateOf<Category?>(null) }

    if (showCategoryManager) {
        CategoryManagerDialog(
            categories = customCategories.filter { it.isCustom },
            onSave = { vm.saveCategory(it) },
            onDelete = { categoryToDelete = it },
            onDismiss = { showCategoryManager = false }
        )
    }

    categoryToDelete?.let { category ->
        AlertDialog(
            onDismissRequest = { categoryToDelete = null },
            title = { Text("Delete Category") },
            text = { Text("Are you sure you want to delete the category '${category.name}'?") },
            confirmButton = {
                TextButton(onClick = {
                    vm.deleteCategory(category, null)
                    categoryToDelete = null
                }) {
                    Text("Delete", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { categoryToDelete = null }) {
                    Text("Cancel")
                }
            }
        )
    }

    Scaffold(
        topBar = {
            CenterAlignedTopAppBar(
                title = { 
                    Text(
                        "Your Library", 
                        fontWeight = FontWeight.Black,
                        style = MaterialTheme.typography.titleLarge
                    ) 
                },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = { showCategoryManager = true }) {
                        Icon(Icons.Default.Category, contentDescription = "Manage Categories")
                    }
                }
            )
        }
    ) { innerPadding ->
        if (allCards.isEmpty()) {
            Box(
                modifier = Modifier
                    .padding(innerPadding)
                    .fillMaxSize(), 
                contentAlignment = Alignment.Center
            ) {
                Text(
                    "Your history is empty",
                    color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f),
                    style = MaterialTheme.typography.bodyLarge
                )
            }
        } else {
            LazyVerticalGrid(
                columns = GridCells.Fixed(1),
                modifier = Modifier
                    .padding(innerPadding)
                    .fillMaxSize(),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                items(allCards) { card ->
                    LibraryCardItem(
                        card = card,
                        onEdit = { 
                            val mode = when {
                                !card.draftCategory.isNullOrBlank() -> card.draftCategory
                                card.category.contains("MOVIE", ignoreCase = true) || 
                                card.category.contains("TV", ignoreCase = true) ||
                                card.category.contains("FILM", ignoreCase = true) -> "movie"
                                card.category.contains("MUSIC", ignoreCase = true) || 
                                card.category.contains("SONG", ignoreCase = true) ||
                                card.category.contains("ALBUM", ignoreCase = true) ||
                                card.category.contains("TRACK", ignoreCase = true) -> "music"
                                card.category.contains("GAME", ignoreCase = true) ||
                                card.category.contains("PLAY", ignoreCase = true) -> "game"
                                else -> "movie"
                            }
                            vm.startEditSession(null, card, mode)
                            onEditCard(card) 
                        },
                        onDelete = { vm.deleteLibraryCard(card) }
                    )
                }
            }
        }
    }
}

@Composable
fun LibraryCardItem(
    card: CardData,
    onEdit: () -> Unit,
    onDelete: () -> Unit
) {
    var showDeleteConfirm by remember { mutableStateOf(false) }
    val hazeState = remember { HazeState() }

    if (showDeleteConfirm) {
        AlertDialog(
            onDismissRequest = { showDeleteConfirm = false },
            title = { Text("Delete Card") },
            text = { Text("Are you sure you want to remove this card from your library?") },
            confirmButton = {
                TextButton(onClick = {
                    showDeleteConfirm = false
                    onDelete()
                }) {
                    Text("Delete", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteConfirm = false }) {
                    Text("Cancel")
                }
            }
        )
    }

    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .height(240.dp),
        shape = MaterialTheme.shapes.extraLarge,
        color = MaterialTheme.colorScheme.surfaceVariant,
        border = androidx.compose.foundation.BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f))
    ) {
        Box(modifier = Modifier.fillMaxSize()) {
            // Main Card Content
            Box(modifier = Modifier.fillMaxSize().hazeSource(state = hazeState)) {
                if (!card.thumbnailPath.isNullOrEmpty()) {
                    coil.compose.AsyncImage(
                        model = card.thumbnailPath,
                        contentDescription = null,
                        modifier = Modifier.fillMaxSize(),
                        contentScale = androidx.compose.ui.layout.ContentScale.Crop
                    )
                } else {
                    CardPreview(
                        title = card.title,
                        category = card.category,
                        genres = card.genres,
                        subtitle = card.subtitle,
                        imageModel = card.imageUrl,
                        modifier = Modifier.fillMaxSize(),
                        aspectRatio = card.aspectRatio,
                        cardCorner = 0f,
                        posterCorner = card.posterCorner,
                        windowCorner = card.windowCorner,
                        posterScale = card.posterScale,
                        posterX = card.posterX,
                        posterY = card.posterY,
                        frameHeight = card.frameHeight,
                        bgType = card.bgType,
                        bgBlur = card.bgBlur,
                        bgZoom = card.bgZoom,
                        bgOpacity = card.bgOpacity,
                        solidBgColor = Color(card.solidBgColor.toULong()),
                        bgGradientStart = Color(card.bgGradientStart.toULong()),
                        bgGradientEnd = Color(card.bgGradientEnd.toULong()),
                        titleSize = card.titleSize * 0.8f,
                        subtitleSize = card.subtitleSize * 0.8f,
                        categorySize = card.categorySize * 0.8f,
                        genresSize = card.genresSize * 0.8f,
                        titleColor = Color(card.titleColor.toULong()),
                        useGradientText = card.useGradientText,
                        gradientStart = Color(card.textGradientStart.toULong()),
                        gradientEnd = Color(card.textGradientEnd.toULong()),
                        showText = true,
                        showDesc = false,
                        showCategoryLine = card.showCategoryLine,
                        applyFontToAll = card.applyFontToAll
                    )
                }
            }

            // Glass Title Overlay
            Box(
                modifier = Modifier
                    .align(Alignment.Center)
                    .padding(horizontal = 48.dp)
                    .clip(RoundedCornerShape(24.dp))
                    .hazeEffect(
                        state = hazeState,
                        style = HazeStyle(
                            backgroundColor = Color.Black.copy(alpha = 0.2f),
                            blurRadius = 12.dp,
                            tint = HazeTint(Color.White.copy(alpha = 0.1f))
                        )
                    )
                    .background(Color.White.copy(alpha = 0.05f))
                    .border(1.dp, Color.White.copy(alpha = 0.15f), RoundedCornerShape(24.dp))
                    .padding(horizontal = 20.dp, vertical = 12.dp)
            ) {
                Text(
                    text = card.title,
                    color = Color.White,
                    fontWeight = FontWeight.Bold,
                    fontSize = 18.sp,
                    textAlign = TextAlign.Center,
                    maxLines = 2,
                    overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis
                )
            }

            // Actions
            Row(
                modifier = Modifier
                    .align(Alignment.BottomEnd)
                    .padding(16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilledIconButton(
                    onClick = onEdit,
                    colors = IconButtonDefaults.filledIconButtonColors(
                        containerColor = MaterialTheme.colorScheme.primary,
                        contentColor = MaterialTheme.colorScheme.onPrimary
                    ),
                    modifier = Modifier.size(40.dp)
                ) {
                    Icon(Icons.Default.Edit, contentDescription = "Edit", modifier = Modifier.size(20.dp))
                }
                FilledIconButton(
                    onClick = { showDeleteConfirm = true },
                    colors = IconButtonDefaults.filledIconButtonColors(
                        containerColor = MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.9f),
                        contentColor = MaterialTheme.colorScheme.onErrorContainer
                    ),
                    modifier = Modifier.size(40.dp)
                ) {
                    Icon(Icons.Default.Delete, contentDescription = "Delete", modifier = Modifier.size(20.dp))
                }
            }
        }
    }
}

@Composable
fun CategoryManagerDialog(
    categories: List<Category>,
    onSave: (Category) -> Unit,
    onDelete: (Category) -> Unit,
    onDismiss: () -> Unit
) {
    var showCreateDialog by remember { mutableStateOf(false) }

    if (showCreateDialog) {
        CreateCategoryDialog(
            onSave = { onSave(it); showCreateDialog = false },
            onDismiss = { showCreateDialog = false }
        )
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Manage Categories", fontWeight = FontWeight.Bold) },
        text = {
            Column(modifier = Modifier.fillMaxWidth()) {
                Text(
                    "Create categories for use in the editor.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(bottom = 16.dp)
                )
                
                categories.forEach { category ->
                    ListItem(
                        headlineContent = { Text(category.name) },
                        leadingContent = { Icon(getIconForName(category.iconName), null) },
                        trailingContent = {
                            IconButton(onClick = { onDelete(category) }) {
                                Icon(Icons.Default.Delete, null, tint = MaterialTheme.colorScheme.error)
                            }
                        },
                        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                    )
                }
                
                Spacer(Modifier.height(8.dp))
                
                Button(
                    onClick = { showCreateDialog = true },
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.medium
                ) {
                    Icon(Icons.Default.Add, null)
                    Spacer(Modifier.width(8.dp))
                    Text("New Category")
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) { Text("Close") }
        }
    )
}

@Composable
fun CreateCategoryDialog(
    onSave: (Category) -> Unit,
    onDismiss: () -> Unit
) {
    var name by remember { mutableStateOf("") }
    var selectedIcon by remember { mutableStateOf("Folder") }
    
    val icons = listOf("Folder", "Star", "Book", "Favorite")

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("New Category", fontWeight = FontWeight.Bold) },
        text = {
            Column {
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text("Category Name") },
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.medium
                )
                Spacer(Modifier.height(24.dp))
                Text("Select Icon", style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
                Row(
                    modifier = Modifier.fillMaxWidth().padding(top = 12.dp),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    icons.forEach { iconName ->
                        val isSelected = selectedIcon == iconName
                        IconButton(
                            onClick = { selectedIcon = iconName },
                            modifier = Modifier
                                .background(
                                    if (isSelected) MaterialTheme.colorScheme.primaryContainer 
                                    else Color.Transparent, 
                                    CircleShape
                                )
                                .border(
                                    if (isSelected) 1.dp else 0.dp,
                                    if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
                                    CircleShape
                                )
                        ) {
                            Icon(
                                getIconForName(iconName), 
                                null,
                                tint = if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    if (name.isNotBlank()) {
                        onSave(Category(
                            id = java.util.UUID.randomUUID().toString(), 
                            name = name, 
                            iconName = selectedIcon,
                            colorToken = "0xFF000000"
                        ))
                    }
                },
                enabled = name.isNotBlank(),
                shape = MaterialTheme.shapes.medium
            ) {
                Text("Save")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("Cancel") }
        }
    )
}
