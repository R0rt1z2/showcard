package com.showcard.app.data.local

import androidx.room.*
import kotlinx.coroutines.flow.Flow

@Dao
interface CardDao {
    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertCard(card: CardEntity)

    @Query("SELECT * FROM cards WHERE isDraft = 1 AND draftCategory = :category LIMIT 1")
    suspend fun getDraftForCategory(category: String): CardEntity?

    @Query("DELETE FROM cards WHERE isDraft = 1 AND draftCategory = :category")
    suspend fun deleteDraftForCategory(category: String)

    @Query("SELECT * FROM cards WHERE isDraft = 0 ORDER BY lastModified DESC")
    fun getAllSavedCards(): Flow<List<CardEntity>>

    @Delete
    suspend fun deleteCard(card: CardEntity)
    
    @Query("SELECT * FROM cards WHERE id = :id")
    suspend fun getCardById(id: Int): CardEntity?

    @Query("UPDATE cards SET draftCategory = 'movie' WHERE draftCategory = :categoryId")
    suspend fun reassignCards(categoryId: String)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertCategory(category: CategoryEntity)

    @Query("SELECT * FROM categories")
    fun getAllCategories(): Flow<List<CategoryEntity>>

    @Delete
    suspend fun deleteCategory(category: CategoryEntity)
}
