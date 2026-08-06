package com.showcard.app.ui

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.runTest
import org.junit.Assert.*
import org.junit.Test
import com.showcard.app.model.ResultItem
import com.showcard.app.data.SearchRepository
import com.showcard.app.data.PreferenceManager
import com.showcard.app.data.ChangelogRepository
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.test.setMain
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import org.junit.After
import org.junit.Before

class FakeRepo : SearchRepository {
    override suspend fun searchMovies(query: String): List<ResultItem> {
        return listOf(ResultItem(id = "1", title = "Fake Movie", subtitle = "", image = null))
    }

    override suspend fun searchMusic(query: String): List<ResultItem> {
        return listOf(ResultItem(id = "2", title = "Fake Song", subtitle = "Artist", image = null))
    }

    override suspend fun searchGames(query: String): List<ResultItem> {
        return listOf(ResultItem(id = "3", title = "Fake Game", subtitle = "", image = null))
    }

    override suspend fun fetchLastFmRecent(username: String): ResultItem? = null
    override suspend fun fetchListenBrainzRecent(username: String): ResultItem? = null
    override suspend fun importFromDeezer(trackId: String): ResultItem? = null
    override suspend fun importFromSpotify(trackId: String): ResultItem? = null
}

@OptIn(ExperimentalCoroutinesApi::class)
class MainViewModelTest {
    private val testDispatcher = UnconfinedTestDispatcher()

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun testSearchProvidesResults() = runTest {
        val prefs = mockk<PreferenceManager>(relaxed = true)
        val changelogRepo = mockk<ChangelogRepository>(relaxed = true)
        
        every { prefs.isMaterialYouEnabled } returns flowOf(true)
        every { prefs.themeMode } returns flowOf("system")
        every { prefs.lastFmUsername } returns flowOf(null)
        every { prefs.listenBrainzUsername } returns flowOf(null)
        every { changelogRepo.getChangelogForCurrentVersion() } returns flowOf(null)

        val vm = MainViewModel(
            repo = FakeRepo(),
            prefs = prefs,
            changelogRepo = changelogRepo
        )
        vm.setActiveMode("movie")
        vm.search("anything")
        advanceUntilIdle()
        val results = vm.results.value
        assertEquals(1, results.size)
        assertEquals("Fake Movie", results[0].title)
    }
}
