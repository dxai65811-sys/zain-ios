package com.dx.noor

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.blur
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat

@Composable
fun GoalChips(selected: Int, onSelect: (Int) -> Unit) {
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        listOf(5, 10, 15, 20).forEach { goal ->
            val isSelected = goal == selected
            Box(
                modifier = Modifier
                    .background(
                        if (isSelected) Gold else Color.White.copy(alpha = 0.06f),
                        RoundedCornerShape(50)
                    )
                    .border(
                        1.dp,
                        if (isSelected) Gold else Color.White.copy(alpha = 0.25f),
                        RoundedCornerShape(50)
                    )
                    .clickable { onSelect(goal) }
                    .padding(horizontal = 18.dp, vertical = 9.dp)
            ) {
                Text(
                    "$goal آيات",
                    color = if (isSelected) Color.Black else Color.White,
                    fontWeight = FontWeight.Bold, fontSize = 15.sp
                )
            }
        }
    }
}

@Composable
fun MemorizeScreen(store: NoorStore, bump: () -> Unit) {
    var goal by remember { mutableIntStateOf(store.dailyGoal) }
    val today = store.todayCount()
    val plan = remember(store.memorized, goal) {
        val list = mutableListOf<Pair<Surah, Int>>()
        for (surah in QuranData.surahs) {
            for (index in surah.ayahs.indices) {
                if (!store.isMemorized(surah.number, index)) {
                    list.add(surah to index)
                    if (list.size >= goal) break
                }
            }
            if (list.size >= goal) break
        }
        list
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("الحفظ", "خطة اليوم وسلسلة أيامك") }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(contentAlignment = Alignment.Center) {
                            CircularProgressIndicator(
                                progress = { if (goal == 0) 0f else (today.toFloat() / goal).coerceAtMost(1f) },
                                color = Gold,
                                trackColor = Color.White.copy(alpha = 0.12f),
                                strokeWidth = 8.dp,
                                modifier = Modifier.size(96.dp)
                            )
                            Text("$today/$goal", color = Color.White,
                                fontWeight = FontWeight.Bold, fontSize = 17.sp)
                        }
                        Spacer(Modifier.width(20.dp))
                        Column {
                            Text("هدف اليوم", color = Color.White, fontSize = 19.sp,
                                fontWeight = FontWeight.Bold)
                            Text(
                                if (today >= goal) "أنجزت هدف اليوم، بارك الله فيك"
                                else "باقي ${goal - today} آيات على هدفك",
                                color = Color.White.copy(alpha = 0.65f), fontSize = 14.sp
                            )
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "سلسلة الأيام: ${store.streak()} · المحفوظ كله: ${store.memorized.size}",
                                color = GoldLight, fontSize = 14.sp, fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                    Spacer(Modifier.height(16.dp))
                    GoalChips(goal) { goal = it; store.dailyGoal = it; bump() }
                }
            }
        }
        item {
            Text(
                "آيات خطة اليوم",
                color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold,
                modifier = Modifier.padding(horizontal = 20.dp)
            )
        }
        if (plan.isEmpty()) {
            item {
                Text(
                    "ما شاء الله، أتممت حفظ المصحف كله",
                    color = GoldLight, fontSize = 18.sp, textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(24.dp)
                )
            }
        }
        items(plan) { (surah, index) ->
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "سورة ${surah.name} · الآية ${index + 1}",
                        color = GoldLight, fontSize = 14.sp, fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(
                        surah.ayahs[index],
                        fontSize = store.fontSize.sp,
                        lineHeight = (store.fontSize * 1.9f).sp,
                        color = Color.White, fontFamily = FontFamily.Serif
                    )
                    Spacer(Modifier.height(12.dp))
                    Button(
                        onClick = { store.setMemorized(surah.number, index, true); bump() },
                        colors = ButtonDefaults.buttonColors(
                            containerColor = Gold, contentColor = Color.Black
                        ),
                        modifier = Modifier.fillMaxWidth()
                    ) { Text("حفظتها ✓", fontWeight = FontWeight.Bold, fontSize = 16.sp) }
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun ReciteScreen(store: NoorStore, bump: () -> Unit) {
    val context = LocalContext.current
    var surahIndex by remember { mutableIntStateOf(0) }
    var ayahIndex by remember { mutableIntStateOf(0) }
    var voiceMode by remember { mutableStateOf(true) }
    var revealed by remember { mutableStateOf(false) }
    var sessionCorrect by remember { mutableIntStateOf(0) }
    var sessionTotal by remember { mutableIntStateOf(0) }

    var recording by remember { mutableStateOf(false) }
    var transcript by remember { mutableStateOf("") }
    var result by remember { mutableStateOf<List<Boolean>?>(null) }
    var speechError by remember { mutableStateOf<String?>(null) }
    var hasPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED
        )
    }

    val recognizer = remember {
        if (SpeechRecognizer.isRecognitionAvailable(context)) {
            SpeechRecognizer.createSpeechRecognizer(context)
        } else null
    }
    DisposableEffect(Unit) {
        onDispose {
            try { recognizer?.destroy() } catch (e: Exception) { }
        }
    }

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        hasPermission = granted
        if (!granted) speechError = "نحتاج إذن الميكروفون للتسميع الصوتي. فعّله من إعدادات الجهاز."
    }

    val surah = QuranData.surahs.getOrNull(surahIndex) ?: return
    val ayah = surah.ayahs.getOrNull(ayahIndex) ?: ""

    fun resetAyahState() {
        revealed = false
        transcript = ""
        result = null
        speechError = null
        recording = false
    }

    fun nextAyah() {
        resetAyahState()
        if (ayahIndex + 1 < surah.ayahs.size) {
            ayahIndex++
        } else if (surahIndex + 1 < QuranData.surahs.size) {
            surahIndex++
            ayahIndex = 0
        }
    }

    fun startListening() {
        if (!hasPermission) {
            permissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
            return
        }
        val rec = recognizer
        if (rec == null) {
            speechError = "التعرف على الصوت غير متاح على هذا الجهاز."
            return
        }
        transcript = ""
        result = null
        speechError = null
        rec.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onError(error: Int) {
                recording = false
                if (transcript.isNotBlank()) {
                    result = ArabicNormalizer.compare(ayah, transcript)
                } else if (error != SpeechRecognizer.ERROR_NO_MATCH &&
                    error != SpeechRecognizer.ERROR_SPEECH_TIMEOUT
                ) {
                    speechError = "حدث خطأ في التعرف على الصوت، حاول مرة أخرى."
                } else {
                    speechError = "لم نسمع شيئًا، قرّب الميكروفون وحاول مرة أخرى."
                }
            }
            override fun onResults(results: Bundle?) {
                recording = false
                val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull() ?: ""
                if (best.isNotBlank()) transcript = best
                result = ArabicNormalizer.compare(ayah, transcript)
            }
            override fun onPartialResults(partialResults: Bundle?) {
                val matches =
                    partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull()
                if (!best.isNullOrBlank()) transcript = best
            }
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        try {
            rec.startListening(intent)
            recording = true
        } catch (e: Exception) {
            speechError = "تعذر بدء التسجيل، حاول مرة أخرى."
        }
    }

    fun stopListening() {
        try { recognizer?.stopListening() } catch (e: Exception) { }
        recording = false
        if (transcript.isNotBlank()) {
            result = ArabicNormalizer.compare(ayah, transcript)
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("التسميع", "سمّع بصوتك ونور يصحح لك") }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                listOf(true to "صوتي", false to "يدوي").forEach { (mode, label) ->
                    val selected = voiceMode == mode
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .background(
                                if (selected) Gold else Color.White.copy(alpha = 0.06f),
                                RoundedCornerShape(50)
                            )
                            .border(
                                1.dp,
                                if (selected) Gold else Color.White.copy(alpha = 0.25f),
                                RoundedCornerShape(50)
                            )
                            .clickable { voiceMode = mode; resetAyahState() }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            label,
                            color = if (selected) Color.Black else Color.White,
                            fontWeight = FontWeight.Bold
                        )
                    }
                }
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "‹ السابق",
                    color = if (surahIndex > 0) GoldLight else Color.White.copy(alpha = 0.3f),
                    modifier = Modifier
                        .clickable {
                            if (surahIndex > 0) {
                                surahIndex--; ayahIndex = 0; resetAyahState()
                            }
                        }
                        .padding(8.dp)
                )
                Spacer(Modifier.weight(1f))
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        "سورة ${surah.name}",
                        color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Bold,
                        fontFamily = FontFamily.Serif
                    )
                    Text(
                        "الآية ${ayahIndex + 1} من ${surah.ayahs.size}",
                        color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                    )
                }
                Spacer(Modifier.weight(1f))
                Text(
                    "التالي ›",
                    color = if (surahIndex < QuranData.surahs.size - 1) GoldLight
                    else Color.White.copy(alpha = 0.3f),
                    modifier = Modifier
                        .clickable {
                            if (surahIndex < QuranData.surahs.size - 1) {
                                surahIndex++; ayahIndex = 0; resetAyahState()
                            }
                        }
                        .padding(8.dp)
                )
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    val firstWord = ayah.split(" ").firstOrNull() ?: ""
                    Text(
                        "تلميح: $firstWord …",
                        color = GoldLight, fontSize = 15.sp, fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(12.dp))
                    if (voiceMode) {
                        if (result == null) {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif,
                                modifier = Modifier
                                    .blur(14.dp)
                                    .alpha(0.55f)
                            )
                        }
                    } else {
                        if (revealed) {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif
                            )
                        } else {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif,
                                modifier = Modifier
                                    .blur(14.dp)
                                    .alpha(0.55f)
                                    .clickable { revealed = true }
                            )
                            Spacer(Modifier.height(10.dp))
                            Text(
                                "اضغط على الآية لكشفها",
                                color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                            )
                        }
                    }

                    val flags = result
                    if (voiceMode && flags != null) {
                        val words = ayah.split(" ").filter { it.isNotBlank() }
                        val correct = flags.count { it }
                        val percent = if (flags.isEmpty()) 0 else correct * 100 / flags.size
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "دقتك: $percent٪ · " + when {
                                percent >= 90 -> "ممتاز، ما شاء الله"
                                percent >= 70 -> "جيد، واصل"
                                else -> "حاول مرة أخرى"
                            },
                            color = GoldLight, fontSize = 19.sp, fontWeight = FontWeight.Bold
                        )
                        Spacer(Modifier.height(10.dp))
                        Text(
                            buildAnnotatedString {
                                words.forEachIndexed { i, word ->
                                    val ok = flags.getOrNull(i) == true
                                    withStyle(
                                        SpanStyle(
                                            color = if (ok) GoldLight else Color(0xFFFF6B6B)
                                        )
                                    ) { append(word) }
                                    append(" ")
                                }
                            },
                            fontSize = store.fontSize.sp,
                            lineHeight = (store.fontSize * 1.9f).sp,
                            fontFamily = FontFamily.Serif
                        )
                    }
                }
            }
        }
        if (voiceMode) {
            item {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(92.dp)
                            .background(
                                if (recording) Color(0xFFC0392B) else Gold, CircleShape
                            )
                            .border(
                                3.dp,
                                if (recording) Color(0xFFFF6B6B) else GoldLight,
                                CircleShape
                            )
                            .clickable { if (recording) stopListening() else startListening() },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            if (recording) "إنهاء" else "سمّع",
                            fontSize = 24.sp, fontWeight = FontWeight.Bold,
                            color = if (recording) Color.White else Color.Black
                        )
                    }
                    Spacer(Modifier.height(10.dp))
                    Text(
                        if (recording) "جاري الاستماع… اضغط للإنهاء"
                        else "اضغط وسمّع الآية بصوتك",
                        color = Color.White.copy(alpha = 0.75f), fontSize = 15.sp
                    )
                    if (transcript.isNotBlank()) {
                        Spacer(Modifier.height(12.dp))
                        GoldCard {
                            Column {
                                Text(
                                    "ما سمعه نور",
                                    color = GoldLight, fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold
                                )
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    transcript, color = Color.White, fontSize = 18.sp,
                                    lineHeight = 30.sp, fontFamily = FontFamily.Serif
                                )
                            }
                        }
                    }
                    val error = speechError
                    if (error != null) {
                        Spacer(Modifier.height(10.dp))
                        Text(
                            error, color = Color(0xFFFF9B9B), fontSize = 14.sp,
                            textAlign = TextAlign.Center
                        )
                    }
                    if (result != null) {
                        Spacer(Modifier.height(12.dp))
                        OutlinedButton(onClick = { resetAyahState() }) {
                            Text("إعادة المحاولة", color = GoldLight)
                        }
                    }
                }
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Button(
                    onClick = {
                        store.setMemorized(surah.number, ayahIndex, true)
                        sessionCorrect++; sessionTotal++
                        bump(); nextAyah()
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Gold, contentColor = Color.Black
                    ),
                    modifier = Modifier.weight(1f)
                ) { Text("حفظتها ✓", fontWeight = FontWeight.Bold, fontSize = 16.sp) }
                OutlinedButton(
                    onClick = { sessionTotal++; nextAyah() },
                    modifier = Modifier.weight(1f)
                ) { Text("لسه", color = Color.White, fontSize = 16.sp) }
            }
        }
        if (sessionTotal > 0) {
            item {
                Text(
                    "نتيجة الجلسة: حفظت $sessionCorrect من $sessionTotal",
                    color = Color.White.copy(alpha = 0.7f), fontSize = 15.sp,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp)
                )
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun StatsScreen(store: NoorStore) {
    val memorized = store.memorized.size
    val total = QuranData.totalAyahs
    val percent = if (total == 0) 0f else memorized.toFloat() / total
    val started = QuranData.surahs.filter { surah ->
        surah.ayahs.indices.any { store.isMemorized(surah.number, it) }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("إحصائياتي", "تقدمك في حفظ كتاب الله") }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        CircularProgressIndicator(
                            progress = { percent },
                            color = Gold,
                            trackColor = Color.White.copy(alpha = 0.12f),
                            strokeWidth = 10.dp,
                            modifier = Modifier.size(140.dp)
                        )
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text(
                                String.format("%.1f٪", percent * 100),
                                color = Color.White, fontSize = 28.sp,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                "من المصحف",
                                color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                            )
                        }
                    }
                    Spacer(Modifier.height(18.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceEvenly
                    ) {
                        StatItem("آية محفوظة", "$memorized")
                        StatItem("المتبقي", "${total - memorized}")
                        StatItem("أيام متتالية", "${store.streak()}")
                    }
                }
            }
        }
        if (started.isEmpty()) {
            item {
                Text(
                    "ابدأ من قسم الحفظ، وستظهر إحصائياتك هنا",
                    color = Color.White.copy(alpha = 0.65f), fontSize = 16.sp,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(24.dp)
                )
            }
        } else {
            item {
                Text(
                    "تقدم السور",
                    color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 20.dp)
                )
            }
            items(started) { surah ->
                val done = surah.ayahs.indices.count { store.isMemorized(surah.number, it) }
                GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                    Column {
                        Row {
                            Text(
                                "سورة ${surah.name}",
                                color = Color.White, fontSize = 17.sp,
                                fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif,
                                modifier = Modifier.weight(1f)
                            )
                            Text(
                                "$done/${surah.ayahs.size}",
                                color = GoldLight, fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                        Spacer(Modifier.height(8.dp))
                        LinearProgressIndicator(
                            progress = { done.toFloat() / surah.ayahs.size },
                            color = Gold,
                            trackColor = Color.White.copy(alpha = 0.12f),
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun StatItem(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, color = GoldLight, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text(label, color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp)
    }
}

@Composable
fun SettingsScreen(store: NoorStore, bump: () -> Unit) {
    var fontSize by remember { mutableStateOf(store.fontSize) }
    var goal by remember { mutableIntStateOf(store.dailyGoal) }
    var confirmReset by remember { mutableStateOf(false) }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("الإعدادات") }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "حجم خط الآيات",
                        color = GoldLight, fontSize = 17.sp, fontWeight = FontWeight.Bold
                    )
                    Slider(
                        value = fontSize,
                        onValueChange = { fontSize = it; store.fontSize = it },
                        valueRange = 18f..36f,
                        colors = SliderDefaults.colors(thumbColor = Gold, activeTrackColor = Gold)
                    )
                    Text(
                        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
                        fontSize = fontSize.sp, color = Color.White,
                        fontFamily = FontFamily.Serif
                    )
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "الهدف اليومي",
                        color = GoldLight, fontSize = 17.sp, fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(12.dp))
                    GoalChips(goal) { goal = it; store.dailyGoal = it; bump() }
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "تصفير التقدم",
                        color = Color(0xFFFF9B9B), fontSize = 17.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "سيتم حذف كل الآيات المحفوظة والإحصائيات نهائيًا.",
                        color = Color.White.copy(alpha = 0.65f), fontSize = 14.sp
                    )
                    Spacer(Modifier.height(12.dp))
                    if (!confirmReset) {
                        OutlinedButton(onClick = { confirmReset = true }) {
                            Text("تصفير كل التقدم", color = Color(0xFFFF9B9B))
                        }
                    } else {
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Button(
                                onClick = {
                                    store.resetAll()
                                    confirmReset = false
                                    bump()
                                },
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = Color(0xFFC0392B),
                                    contentColor = Color.White
                                )
                            ) { Text("نعم، صفّر", fontWeight = FontWeight.Bold) }
                            OutlinedButton(onClick = { confirmReset = false }) {
                                Text("إلغاء", color = Color.White)
                            }
                        }
                    }
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("☾", fontSize = 34.sp, color = GoldLight)
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "نور | Noor — رفيقك لحفظ كتاب الله وتسميعه.",
                        color = Color.White.copy(alpha = 0.8f), fontSize = 14.sp,
                        textAlign = TextAlign.Center
                    )
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun ReciteScreen(store: NoorStore, bump: () -> Unit) {
    val context = LocalContext.current
    var surahIndex by remember { mutableIntStateOf(0) }
    var ayahIndex by remember { mutableIntStateOf(0) }
    var voiceMode by remember { mutableStateOf(true) }
    var revealed by remember { mutableStateOf(false) }
    var sessionCorrect by remember { mutableIntStateOf(0) }
    var sessionTotal by remember { mutableIntStateOf(0) }

    var recording by remember { mutableStateOf(false) }
    var transcript by remember { mutableStateOf("") }
    var result by remember { mutableStateOf<List<Boolean>?>(null) }
    var speechError by remember { mutableStateOf<String?>(null) }
    var hasPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED
        )
    }

    val recognizer = remember {
        if (SpeechRecognizer.isRecognitionAvailable(context)) {
            SpeechRecognizer.createSpeechRecognizer(context)
        } else null
    }
    DisposableEffect(Unit) {
        onDispose {
            try { recognizer?.destroy() } catch (e: Exception) { }
        }
    }

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        hasPermission = granted
        if (!granted) speechError = "نحتاج إذن الميكروفون للتسميع الصوتي. فعّله من إعدادات الجهاز."
    }

    val surah = QuranData.surahs.getOrNull(surahIndex) ?: return
    val ayah = surah.ayahs.getOrNull(ayahIndex) ?: ""

    fun resetAyahState() {
        revealed = false
        transcript = ""
        result = null
        speechError = null
        recording = false
    }

    fun nextAyah() {
        resetAyahState()
        if (ayahIndex + 1 < surah.ayahs.size) {
            ayahIndex++
        } else if (surahIndex + 1 < QuranData.surahs.size) {
            surahIndex++
            ayahIndex = 0
        }
    }

    fun startListening() {
        if (!hasPermission) {
            permissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
            return
        }
        val rec = recognizer
        if (rec == null) {
            speechError = "التعرف على الصوت غير متاح على هذا الجهاز."
            return
        }
        transcript = ""
        result = null
        speechError = null
        rec.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onError(error: Int) {
                recording = false
                if (transcript.isNotBlank()) {
                    result = ArabicNormalizer.compare(ayah, transcript)
                } else if (error != SpeechRecognizer.ERROR_NO_MATCH &&
                    error != SpeechRecognizer.ERROR_SPEECH_TIMEOUT
                ) {
                    speechError = "حدث خطأ في التعرف على الصوت، حاول مرة أخرى."
                } else {
                    speechError = "لم نسمع شيئًا، قرّب الميكروفون وحاول مرة أخرى."
                }
            }
            override fun onResults(results: Bundle?) {
                recording = false
                val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull() ?: ""
                if (best.isNotBlank()) transcript = best
                result = ArabicNormalizer.compare(ayah, transcript)
            }
            override fun onPartialResults(partialResults: Bundle?) {
                val matches =
                    partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val best = matches?.firstOrNull()
                if (!best.isNullOrBlank()) transcript = best
            }
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        try {
            rec.startListening(intent)
            recording = true
        } catch (e: Exception) {
            speechError = "تعذر بدء التسجيل، حاول مرة أخرى."
        }
    }

    fun stopListening() {
        try { recognizer?.stopListening() } catch (e: Exception) { }
        recording = false
        if (transcript.isNotBlank()) {
            result = ArabicNormalizer.compare(ayah, transcript)
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("التسميع", "سمّع بصوتك ونور يصحح لك") }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                listOf(true to "صوتي", false to "يدوي").forEach { (mode, label) ->
                    val selected = voiceMode == mode
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .background(
                                if (selected) Gold else Color.White.copy(alpha = 0.06f),
                                RoundedCornerShape(50)
                            )
                            .border(
                                1.dp,
                                if (selected) Gold else Color.White.copy(alpha = 0.25f),
                                RoundedCornerShape(50)
                            )
                            .clickable { voiceMode = mode; resetAyahState() }
                            .padding(vertical = 10.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            label,
                            color = if (selected) Color.Black else Color.White,
                            fontWeight = FontWeight.Bold
                        )
                    }
                }
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "‹ السابق",
                    color = if (surahIndex > 0) GoldLight else Color.White.copy(alpha = 0.3f),
                    modifier = Modifier
                        .clickable {
                            if (surahIndex > 0) {
                                surahIndex--; ayahIndex = 0; resetAyahState()
                            }
                        }
                        .padding(8.dp)
                )
                Spacer(Modifier.weight(1f))
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        "سورة ${surah.name}",
                        color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Bold,
                        fontFamily = FontFamily.Serif
                    )
                    Text(
                        "الآية ${ayahIndex + 1} من ${surah.ayahs.size}",
                        color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                    )
                }
                Spacer(Modifier.weight(1f))
                Text(
                    "التالي ›",
                    color = if (surahIndex < QuranData.surahs.size - 1) GoldLight
                    else Color.White.copy(alpha = 0.3f),
                    modifier = Modifier
                        .clickable {
                            if (surahIndex < QuranData.surahs.size - 1) {
                                surahIndex++; ayahIndex = 0; resetAyahState()
                            }
                        }
                        .padding(8.dp)
                )
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    val firstWord = ayah.split(" ").firstOrNull() ?: ""
                    Text(
                        "تلميح: $firstWord …",
                        color = GoldLight, fontSize = 15.sp, fontWeight = FontWeight.SemiBold
                    )
                    Spacer(Modifier.height(12.dp))
                    if (voiceMode) {
                        if (result == null) {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif,
                                modifier = Modifier
                                    .blur(14.dp)
                                    .alpha(0.55f)
                            )
                        }
                    } else {
                        if (revealed) {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif
                            )
                        } else {
                            Text(
                                ayah,
                                fontSize = store.fontSize.sp,
                                lineHeight = (store.fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif,
                                modifier = Modifier
                                    .blur(14.dp)
                                    .alpha(0.55f)
                                    .clickable { revealed = true }
                            )
                            Spacer(Modifier.height(10.dp))
                            Text(
                                "اضغط على الآية لكشفها",
                                color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                            )
                        }
                    }

                    val flags = result
                    if (voiceMode && flags != null) {
                        val words = ayah.split(" ").filter { it.isNotBlank() }
                        val correct = flags.count { it }
                        val percent = if (flags.isEmpty()) 0 else correct * 100 / flags.size
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "دقتك: $percent٪ · " + when {
                                percent >= 90 -> "ممتاز، ما شاء الله"
                                percent >= 70 -> "جيد، واصل"
                                else -> "حاول مرة أخرى"
                            },
                            color = GoldLight, fontSize = 19.sp, fontWeight = FontWeight.Bold
                        )
                        Spacer(Modifier.height(10.dp))
                        Text(
                            buildAnnotatedString {
                                words.forEachIndexed { i, word ->
                                    val ok = flags.getOrNull(i) == true
                                    withStyle(
                                        SpanStyle(
                                            color = if (ok) GoldLight else Color(0xFFFF6B6B)
                                        )
                                    ) { append(word) }
                                    append(" ")
                                }
                            },
                            fontSize = store.fontSize.sp,
                            lineHeight = (store.fontSize * 1.9f).sp,
                            fontFamily = FontFamily.Serif
                        )
                    }
                }
            }
        }
        if (voiceMode) {
            item {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(92.dp)
                            .background(
                                if (recording) Color(0xFFC0392B) else Gold, CircleShape
                            )
                            .border(
                                3.dp,
                                if (recording) Color(0xFFFF6B6B) else GoldLight,
                                CircleShape
                            )
                            .clickable { if (recording) stopListening() else startListening() },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            if (recording) "إنهاء" else "سمّع",
                            fontSize = 24.sp, fontWeight = FontWeight.Bold,
                            color = if (recording) Color.White else Color.Black
                        )
                    }
                    Spacer(Modifier.height(10.dp))
                    Text(
                        if (recording) "جاري الاستماع… اضغط للإنهاء"
                        else "اضغط وسمّع الآية بصوتك",
                        color = Color.White.copy(alpha = 0.75f), fontSize = 15.sp
                    )
                    if (transcript.isNotBlank()) {
                        Spacer(Modifier.height(12.dp))
                        GoldCard {
                            Column {
                                Text(
                                    "ما سمعه نور",
                                    color = GoldLight, fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold
                                )
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    transcript, color = Color.White, fontSize = 18.sp,
                                    lineHeight = 30.sp, fontFamily = FontFamily.Serif
                                )
                            }
                        }
                    }
                    val error = speechError
                    if (error != null) {
                        Spacer(Modifier.height(10.dp))
                        Text(
                            error, color = Color(0xFFFF9B9B), fontSize = 14.sp,
                            textAlign = TextAlign.Center
                        )
                    }
                    if (result != null) {
                        Spacer(Modifier.height(12.dp))
                        OutlinedButton(onClick = { resetAyahState() }) {
                            Text("إعادة المحاولة", color = GoldLight)
                        }
                    }
                }
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Button(
                    onClick = {
                        store.setMemorized(surah.number, ayahIndex, true)
                        sessionCorrect++; sessionTotal++
                        bump(); nextAyah()
                    },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Gold, contentColor = Color.Black
                    ),
                    modifier = Modifier.weight(1f)
                ) { Text("حفظتها ✓", fontWeight = FontWeight.Bold, fontSize = 16.sp) }
                OutlinedButton(
                    onClick = { sessionTotal++; nextAyah() },
                    modifier = Modifier.weight(1f)
                ) { Text("لسه", color = Color.White, fontSize = 16.sp) }
            }
        }
        if (sessionTotal > 0) {
            item {
                Text(
                    "نتيجة الجلسة: حفظت $sessionCorrect من $sessionTotal",
                    color = Color.White.copy(alpha = 0.7f), fontSize = 15.sp,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp)
                )
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun StatsScreen(store: NoorStore) {
    val memorized = store.memorized.size
    val total = QuranData.totalAyahs
    val percent = if (total == 0) 0f else memorized.toFloat() / total
    val started = QuranData.surahs.filter { surah ->
        surah.ayahs.indices.any { store.isMemorized(surah.number, it) }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("إحصائياتي", "تقدمك في حفظ كتاب الله") }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        CircularProgressIndicator(
                            progress = { percent },
                            color = Gold,
                            trackColor = Color.White.copy(alpha = 0.12f),
                            strokeWidth = 10.dp,
                            modifier = Modifier.size(140.dp)
                        )
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text(
                                String.format("%.1f٪", percent * 100),
                                color = Color.White, fontSize = 28.sp,
                                fontWeight = FontWeight.Bold
                            )
                            Text(
                                "من المصحف",
                                color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp
                            )
                        }
                    }
                    Spacer(Modifier.height(18.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceEvenly
                    ) {
                        StatItem("آية محفوظة", "$memorized")
                        StatItem("المتبقي", "${total - memorized}")
                        StatItem("أيام متتالية", "${store.streak()}")
                    }
                }
            }
        }
        if (started.isEmpty()) {
            item {
                Text(
                    "ابدأ من قسم الحفظ، وستظهر إحصائياتك هنا",
                    color = Color.White.copy(alpha = 0.65f), fontSize = 16.sp,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(24.dp)
                )
            }
        } else {
            item {
                Text(
                    "تقدم السور",
                    color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 20.dp)
                )
            }
            items(started) { surah ->
                val done = surah.ayahs.indices.count { store.isMemorized(surah.number, it) }
                GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                    Column {
                        Row {
                            Text(
                                "سورة ${surah.name}",
                                color = Color.White, fontSize = 17.sp,
                                fontWeight = FontWeight.Bold, fontFamily = FontFamily.Serif,
                                modifier = Modifier.weight(1f)
                            )
                            Text(
                                "$done/${surah.ayahs.size}",
                                color = GoldLight, fontSize = 14.sp,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                        Spacer(Modifier.height(8.dp))
                        LinearProgressIndicator(
                            progress = { done.toFloat() / surah.ayahs.size },
                            color = Gold,
                            trackColor = Color.White.copy(alpha = 0.12f),
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}

@Composable
fun StatItem(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, color = GoldLight, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text(label, color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp)
    }
}

@Composable
fun SettingsScreen(store: NoorStore, bump: () -> Unit) {
    var fontSize by remember { mutableStateOf(store.fontSize) }
    var goal by remember { mutableIntStateOf(store.dailyGoal) }
    var confirmReset by remember { mutableStateOf(false) }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { ScreenHeader("الإعدادات") }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "حجم خط الآيات",
                        color = GoldLight, fontSize = 17.sp, fontWeight = FontWeight.Bold
                    )
                    Slider(
                        value = fontSize,
                        onValueChange = { fontSize = it; store.fontSize = it },
                        valueRange = 18f..36f,
                        colors = SliderDefaults.colors(thumbColor = Gold, activeTrackColor = Gold)
                    )
                    Text(
                        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
                        fontSize = fontSize.sp, color = Color.White,
                        fontFamily = FontFamily.Serif
                    )
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "الهدف اليومي",
                        color = GoldLight, fontSize = 17.sp, fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(12.dp))
                    GoalChips(goal) { goal = it; store.dailyGoal = it; bump() }
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column {
                    Text(
                        "تصفير التقدم",
                        color = Color(0xFFFF9B9B), fontSize = 17.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "سيتم حذف كل الآيات المحفوظة والإحصائيات نهائيًا.",
                        color = Color.White.copy(alpha = 0.65f), fontSize = 14.sp
                    )
                    Spacer(Modifier.height(12.dp))
                    if (!confirmReset) {
                        OutlinedButton(onClick = { confirmReset = true }) {
                            Text("تصفير كل التقدم", color = Color(0xFFFF9B9B))
                        }
                    } else {
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Button(
                                onClick = {
                                    store.resetAll()
                                    confirmReset = false
                                    bump()
                                },
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = Color(0xFFC0392B),
                                    contentColor = Color.White
                                )
                            ) { Text("نعم، صفّر", fontWeight = FontWeight.Bold) }
                            OutlinedButton(onClick = { confirmReset = false }) {
                                Text("إلغاء", color = Color.White)
                            }
                        }
                    }
                }
            }
        }
        item {
            GoldCard(modifier = Modifier.padding(horizontal = 20.dp)) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("☾", fontSize = 34.sp, color = GoldLight)
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "نور | Noor — رفيقك لحفظ كتاب الله وتسميعه.",
                        color = Color.White.copy(alpha = 0.8f), fontSize = 14.sp,
                        textAlign = TextAlign.Center
                    )
                    Spacer(Modifier.height(14.dp))
                    Text(
                        "الحقوق محفوظة للمبرمج",
                        color = Color.White.copy(alpha = 0.85f), fontSize = 15.sp,
                        fontFamily = FontFamily.Serif
                    )
                    Text(
                        "علاء عبد السلام",
                        color = GoldLight, fontSize = 27.sp, fontWeight = FontWeight.Bold,
                        fontFamily = FontFamily.Serif
                    )
                    Text(
                        "© 2026",
                        color = Color.White.copy(alpha = 0.55f), fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
        item { Spacer(Modifier.height(16.dp)) }
    }
}
