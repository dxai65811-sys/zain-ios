package com.dx.noor

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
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
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import kotlinx.coroutines.delay

val Gold = Color(0xFFD4AF37)
val GoldLight = Color(0xFFE8C45C)
val BgDark = Color(0xFF0A0A0C)
val CardDark = Color(0xFF17171C)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        QuranData.load(this)
        val store = NoorStore(this)
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    primary = Gold,
                    background = BgDark,
                    surface = CardDark,
                    onBackground = Color.White,
                    onSurface = Color.White
                )
            ) {
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                    Surface(modifier = Modifier.fillMaxSize(), color = BgDark) {
                        NoorApp(store)
                    }
                }
            }
        }
    }
}

@Composable
fun NoorBackground(content: @Composable () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    listOf(Color(0xFF14100A), BgDark, Color(0xFF050506))
                )
            )
    ) { content() }
}

@Composable
fun ScreenHeader(title: String, subtitle: String? = null) {
    Column(modifier = Modifier.padding(horizontal = 20.dp, vertical = 14.dp)) {
        Text(title, fontSize = 30.sp, fontWeight = FontWeight.Bold, color = Color.White,
            fontFamily = FontFamily.Serif)
        if (subtitle != null) {
            Text(subtitle, fontSize = 14.sp, color = Color.White.copy(alpha = 0.65f))
        }
    }
}

@Composable
fun GoldCard(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Card(
        modifier = modifier
            .fillMaxWidth()
            .border(1.dp, Gold.copy(alpha = 0.35f), RoundedCornerShape(22.dp)),
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = CardDark)
    ) {
        Box(modifier = Modifier.padding(18.dp)) { content() }
    }
}

@Composable
fun NoorApp(store: NoorStore) {
    var showIntro by remember { mutableStateOf(true) }
    var tab by remember { mutableIntStateOf(0) }
    var refresh by remember { mutableIntStateOf(0) }
    val bump = { refresh++ }

    LaunchedEffect(Unit) {
        delay(2200)
        showIntro = false
    }

    if (showIntro) {
        IntroScreen()
        return
    }

    val tabs = listOf("المصحف", "الحفظ", "التسميع", "إحصائياتي", "الإعدادات")
    Scaffold(
        containerColor = BgDark,
        bottomBar = {
            NavigationBar(containerColor = Color(0xFF101014)) {
                tabs.forEachIndexed { index, label ->
                    NavigationBarItem(
                        selected = tab == index,
                        onClick = { tab = index },
                        icon = { Text(label.take(1), fontSize = 18.sp, fontWeight = FontWeight.Bold) },
                        label = { Text(label, fontSize = 12.sp) },
                        colors = NavigationBarItemDefaults.colors(
                            selectedIconColor = GoldLight,
                            selectedTextColor = GoldLight,
                            unselectedIconColor = Color.White.copy(alpha = 0.6f),
                            unselectedTextColor = Color.White.copy(alpha = 0.6f),
                            indicatorColor = Gold.copy(alpha = 0.18f)
                        )
                    )
                }
            }
        }
    ) { padding ->
        NoorBackground {
            Box(modifier = Modifier.padding(padding)) {
                // refresh read so state changes recompose screens
                val unused = refresh
                when (tab) {
                    0 -> MushafScreen(store) { bump() }
                    1 -> MemorizeScreen(store) { bump() }
                    2 -> ReciteScreen(store) { bump() }
                    3 -> StatsScreen(store)
                    else -> SettingsScreen(store) { bump() }
                }
            }
        }
    }
}

@Composable
fun IntroScreen() {
    NoorBackground {
        Column(
            modifier = Modifier.fillMaxSize(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Box(
                modifier = Modifier
                    .size(150.dp)
                    .border(3.dp, Gold, CircleShape),
                contentAlignment = Alignment.Center
            ) {
                Text("☾", fontSize = 72.sp, color = GoldLight)
            }
            Spacer(Modifier.height(26.dp))
            Text("نور", fontSize = 56.sp, fontWeight = FontWeight.Bold,
                color = Color.White, fontFamily = FontFamily.Serif)
            Text("N O O R", fontSize = 16.sp, color = Gold, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.height(16.dp))
            Text("«وَقُل رَّبِّ زِدْنِي عِلْمًا»", fontSize = 18.sp,
                color = Color.White.copy(alpha = 0.85f), fontFamily = FontFamily.Serif)
        }
    }
}

@Composable
fun MushafScreen(store: NoorStore, bump: () -> Unit) {
    var query by remember { mutableStateOf("") }
    var openSurah by remember { mutableStateOf<Surah?>(null) }

    val current = openSurah
    if (current != null) {
        ReaderScreen(store, current, bump) { openSurah = null }
        return
    }

    Column(modifier = Modifier.fillMaxSize()) {
        ScreenHeader("المصحف", "114 سورة · 6236 آية")
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            placeholder = { Text("ابحث عن سورة بالاسم أو الرقم") },
            singleLine = true,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp),
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = Gold,
                unfocusedBorderColor = Color.White.copy(alpha = 0.25f),
                focusedTextColor = Color.White,
                unfocusedTextColor = Color.White
            )
        )
        Spacer(Modifier.height(12.dp))
        val filtered = QuranData.surahs.filter { surah ->
            query.isBlank() || surah.name.contains(query) ||
                surah.englishName.contains(query, ignoreCase = true) ||
                surah.number.toString() == query.trim()
        }
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(filtered) { surah ->
                val done = surah.ayahs.indices.count { store.isMemorized(surah.number, it) }
                GoldCard(modifier = Modifier
                    .padding(horizontal = 20.dp)
                    .clickable { openSurah = surah }) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(44.dp)
                                .background(Gold.copy(alpha = 0.15f), CircleShape)
                                .border(1.dp, Gold.copy(alpha = 0.5f), CircleShape),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("${surah.number}", color = GoldLight, fontWeight = FontWeight.Bold)
                        }
                        Spacer(Modifier.width(14.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text("سورة ${surah.name}", fontSize = 19.sp,
                                fontWeight = FontWeight.Bold, color = Color.White,
                                fontFamily = FontFamily.Serif)
                            Text(
                                "${if (surah.type == "Meccan") "مكية" else "مدنية"} · ${surah.ayahs.size} آية" +
                                    if (done > 0) " · حفظت $done" else "",
                                fontSize = 13.sp, color = Color.White.copy(alpha = 0.6f)
                            )
                            if (done > 0) {
                                Spacer(Modifier.height(6.dp))
                                LinearProgressIndicator(
                                    progress = { done.toFloat() / surah.ayahs.size },
                                    color = Gold,
                                    trackColor = Color.White.copy(alpha = 0.12f),
                                    modifier = Modifier.fillMaxWidth()
                                )
                            }
                        }
                        if (done == surah.ayahs.size) {
                            Text("✓", color = GoldLight, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}

@Composable
fun ReaderScreen(store: NoorStore, surah: Surah, bump: () -> Unit, onBack: () -> Unit) {
    var fontSize by remember { mutableStateOf(store.fontSize) }
    Column(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("› رجوع", color = GoldLight, fontSize = 17.sp,
                modifier = Modifier
                    .clickable { onBack() }
                    .padding(8.dp))
            Spacer(Modifier.weight(1f))
            Text("سورة ${surah.name}", fontSize = 24.sp, fontWeight = FontWeight.Bold,
                color = Color.White, fontFamily = FontFamily.Serif)
            Spacer(Modifier.weight(1f))
            Spacer(Modifier.width(60.dp))
        }
        Row(
            modifier = Modifier.padding(horizontal = 20.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text("حجم الخط", color = Color.White.copy(alpha = 0.7f), fontSize = 14.sp)
            Slider(
                value = fontSize,
                onValueChange = { fontSize = it; store.fontSize = it },
                valueRange = 18f..36f,
                colors = SliderDefaults.colors(thumbColor = Gold, activeTrackColor = Gold),
                modifier = Modifier.weight(1f)
            )
        }
        Text(
            "اضغط على الآية لتعليمها كمحفوظة",
            color = Color.White.copy(alpha = 0.55f), fontSize = 13.sp,
            modifier = Modifier.padding(horizontal = 20.dp)
        )
        Spacer(Modifier.height(8.dp))
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            if (surah.number != 1 && surah.number != 9) {
                item {
                    Text(
                        "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ",
                        fontSize = fontSize.sp, color = GoldLight,
                        fontFamily = FontFamily.Serif, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 8.dp)
                    )
                }
            }
            items(surah.ayahs.indices.toList()) { index ->
                val memorized = store.isMemorized(surah.number, index)
                GoldCard(modifier = Modifier
                    .padding(horizontal = 20.dp)
                    .clickable {
                        store.setMemorized(surah.number, index, !memorized)
                        bump()
                    }) {
                    Row(verticalAlignment = Alignment.Top) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                surah.ayahs[index],
                                fontSize = fontSize.sp, lineHeight = (fontSize * 1.9f).sp,
                                color = Color.White, fontFamily = FontFamily.Serif
                            )
                        }
                        Spacer(Modifier.width(10.dp))
                        Box(
                            modifier = Modifier
                                .size(34.dp)
                                .background(
                                    if (memorized) Gold else Color.Transparent, CircleShape
                                )
                                .border(1.dp, Gold.copy(alpha = 0.6f), CircleShape),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                if (memorized) "✓" else "${index + 1}",
                                color = if (memorized) Color.Black else GoldLight,
                                fontSize = 13.sp, fontWeight = FontWeight.Bold
                            )
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}
