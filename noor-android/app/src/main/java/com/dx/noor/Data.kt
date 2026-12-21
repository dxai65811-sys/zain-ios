package com.dx.noor

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

data class Surah(
    val number: Int,
    val name: String,
    val englishName: String,
    val type: String,
    val ayahs: List<String>
)

object QuranData {
    var surahs: List<Surah> = emptyList()
        private set

    val totalAyahs: Int get() = surahs.sumOf { it.ayahs.size }

    fun load(context: Context) {
        if (surahs.isNotEmpty()) return
        val text = context.assets.open("quran.json").bufferedReader(Charsets.UTF_8).use { it.readText() }
        val array = JSONArray(text)
        val result = ArrayList<Surah>(array.length())
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            val ayahsArray = obj.getJSONArray("ayahs")
            val ayahs = ArrayList<String>(ayahsArray.length())
            for (j in 0 until ayahsArray.length()) {
                ayahs.add(ayahsArray.getString(j))
            }
            result.add(
                Surah(
                    number = obj.getInt("n"),
                    name = obj.getString("name"),
                    englishName = obj.optString("en"),
                    type = obj.optString("type"),
                    ayahs = ayahs
                )
            )
        }
        surahs = result
    }
}

class NoorStore(context: Context) {
    private val prefs: SharedPreferences =
        context.getSharedPreferences("noor", Context.MODE_PRIVATE)

    var memorized: Set<String>
        get() = prefs.getStringSet("memorized", emptySet()) ?: emptySet()
        set(value) = prefs.edit().putStringSet("memorized", value).apply()

    var dailyGoal: Int
        get() = prefs.getInt("dailyGoal", 10)
        set(value) = prefs.edit().putInt("dailyGoal", value).apply()

    var fontSize: Float
        get() = prefs.getFloat("fontSize", 24f)
        set(value) = prefs.edit().putFloat("fontSize", value).apply()

    fun key(surah: Int, ayahIndex: Int) = "$surah:$ayahIndex"

    fun isMemorized(surah: Int, ayahIndex: Int) = memorized.contains(key(surah, ayahIndex))

    fun setMemorized(surah: Int, ayahIndex: Int, value: Boolean) {
        val set = memorized.toMutableSet()
        if (value) {
            set.add(key(surah, ayahIndex))
            recordToday()
        } else {
            set.remove(key(surah, ayahIndex))
        }
        memorized = set
    }

    private fun todayKey(): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Calendar.getInstance().time)

    private fun recordToday() {
        val days = (prefs.getStringSet("memorizeDays", emptySet()) ?: emptySet()).toMutableSet()
        days.add(todayKey())
        val countKey = "count_" + todayKey()
        prefs.edit()
            .putStringSet("memorizeDays", days)
            .putInt(countKey, prefs.getInt(countKey, 0) + 1)
            .apply()
    }

    fun todayCount(): Int = prefs.getInt("count_" + todayKey(), 0)

    fun streak(): Int {
        val days = prefs.getStringSet("memorizeDays", emptySet()) ?: emptySet()
        val format = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val cal = Calendar.getInstance()
        if (!days.contains(format.format(cal.time))) {
            cal.add(Calendar.DAY_OF_YEAR, -1)
            if (!days.contains(format.format(cal.time))) return 0
        }
        var count = 0
        while (days.contains(format.format(cal.time))) {
            count++
            cal.add(Calendar.DAY_OF_YEAR, -1)
        }
        return count
    }

    fun resetAll() {
        prefs.edit().clear().apply()
    }
}

object ArabicNormalizer {
    fun normalize(text: String): String {
        val sb = StringBuilder()
        for (ch in text) {
            when {
                ch in '\u064B'..'\u065F' -> Unit // tashkeel
                ch == '\u0670' -> Unit // superscript alef
                ch in '\u06D6'..'\u06ED' -> Unit // quranic marks
                ch == '\u0640' -> Unit // tatweel
                ch == 'إ' || ch == 'أ' || ch == 'آ' || ch == 'ٱ' -> sb.append('ا')
                ch == 'ة' -> sb.append('ه')
                ch == 'ى' -> sb.append('ي')
                ch == 'ؤ' -> sb.append('و')
                ch == 'ئ' -> sb.append('ي')
                ch.isLetterOrDigit() || ch == ' ' -> sb.append(ch)
                else -> sb.append(' ')
            }
        }
        return sb.toString().replace(Regex("\\s+"), " ").trim()
    }

    fun words(text: String): List<String> =
        normalize(text).split(" ").filter { it.isNotEmpty() }

    /** Returns per-ayah-word correctness flags, tolerating up to 2 extra spoken words. */
    fun compare(ayah: String, spoken: String): List<Boolean> {
        val target = words(ayah)
        val said = words(spoken)
        val result = MutableList(target.size) { false }
        var si = 0
        for (ti in target.indices) {
            var skipped = 0
            while (si + skipped < said.size && skipped <= 2) {
                if (said[si + skipped] == target[ti]) {
                    result[ti] = true
                    si += skipped + 1
                    break
                }
                skipped++
            }
        }
        return result
    }
}
