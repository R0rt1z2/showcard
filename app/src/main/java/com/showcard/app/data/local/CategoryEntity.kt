package com.showcard.app.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey
import com.showcard.app.model.Category

@Entity(tableName = "categories")
data class CategoryEntity(
    @PrimaryKey val id: String,
    val name: String,
    val iconName: String,
    val colorToken: String
)

fun CategoryEntity.toModel() = Category(
    id = id,
    name = name,
    iconName = iconName,
    colorToken = colorToken,
    isCustom = true
)

fun Category.toEntity() = CategoryEntity(
    id = id,
    name = name,
    iconName = iconName,
    colorToken = colorToken
)
