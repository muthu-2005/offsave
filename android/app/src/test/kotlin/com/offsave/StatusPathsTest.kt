package com.offsave

import com.offsave.StatusPaths.Match
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class StatusPathsTest {
    private val personal = "primary:Android/media/com.whatsapp/WhatsApp/Media/.Statuses"
    private val business = "primary:Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses"

    @Test fun exactStatusFolder() {
        assertEquals(Match.Candidates(listOf(personal)), StatusPaths.match(StatusSource.PERSONAL, personal))
        assertEquals(Match.Candidates(listOf(business)), StatusPaths.match(StatusSource.BUSINESS, business))
    }

    @Test fun everyVisibleParentResolvesToTheHiddenFolder() {
        for (parent in listOf("com.whatsapp", "com.whatsapp/WhatsApp", "com.whatsapp/WhatsApp/Media")) {
            assertEquals(
                Match.Candidates(listOf(personal)),
                StatusPaths.match(StatusSource.PERSONAL, "primary:Android/media/$parent"),
            )
        }
    }

    @Test fun sharedParentServesBothEditions() {
        assertEquals(Match.Candidates(listOf(personal)), StatusPaths.match(StatusSource.PERSONAL, "primary:Android/media"))
        assertEquals(Match.Candidates(listOf(business)), StatusPaths.match(StatusSource.BUSINESS, "primary:Android/media"))
    }

    @Test fun personalPrefixDoesNotMatchBusinessPackage() {
        assertEquals(Match.OtherSource, StatusPaths.match(StatusSource.PERSONAL, "primary:Android/media/com.whatsapp.w4b"))
        assertEquals(Match.OtherSource, StatusPaths.match(StatusSource.BUSINESS, "primary:Android/media/com.whatsapp"))
    }

    @Test fun legacyLocation() {
        assertEquals(
            Match.Candidates(listOf("primary:WhatsApp/Media/.Statuses")),
            StatusPaths.match(StatusSource.PERSONAL, "primary:WhatsApp"),
        )
    }

    @Test fun unknownStatusesFolderIsAccepted() {
        val clone = "primary:DualApp/Android/media/com.whatsapp/WhatsApp/Media/.Statuses"
        assertEquals(Match.Candidates(listOf(clone)), StatusPaths.match(StatusSource.PERSONAL, clone))
    }

    @Test fun unrelatedFoldersAreRejected() {
        assertEquals(Match.Unrelated, StatusPaths.match(StatusSource.PERSONAL, "primary:DCIM/Camera"))
        assertEquals(Match.Unrelated, StatusPaths.match(StatusSource.PERSONAL, "garbage"))
    }

    @Test fun mediaTypes() {
        assertEquals("image/jpeg", MediaTypes.mimeFor("a.JPG"))
        assertEquals("video/mp4", MediaTypes.mimeFor("a.b.mp4"))
        assertNull(MediaTypes.mimeFor(".nomedia"))
        assertNull(MediaTypes.mimeFor("noextension"))
    }

    @Test fun contentComparison() {
        fun same(a: String, b: String) = SavedMediaStore.sameContent(a.byteInputStream(), b.byteInputStream())
        assertTrue(same("abc", "abc"))
        assertFalse(same("abc", "abd"))
        assertFalse(same("abc", "abcd"))
    }
}
