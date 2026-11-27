package run.handset.porchlight

import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.content.MediaType
import androidx.compose.foundation.content.consume
import androidx.compose.foundation.content.contentReceiver
import androidx.compose.foundation.content.hasMediaType
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.clearText
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        setContent { PorchlightTheme { ChatScreen() } }
    }
}

@Immutable
data class Palette(
    val background: Color,
    val bar: Color,
    val theirs: Color,
    val accent: Color,
    val text: Color,
    val secondary: Color,
    val separator: Color,
    val sendDisabled: Color,
    val avatarTop: Color,
    val avatarBottom: Color,
)

val LightPalette = Palette(
    background = Color(0xFFFFFFFF),
    bar = Color(0xFFF9F9F9),
    theirs = Color(0xFFF2F2F7),
    accent = Color(0xFF007AFF),
    text = Color(0xFF000000),
    secondary = Color(0xFF8A8A8E),
    separator = Color(0xFFC6C6C8),
    sendDisabled = Color(0xFFC7C7CC),
    avatarTop = Color(0xFFFF9500),
    avatarBottom = Color(0xFFFF2D55),
)

val DarkPalette = Palette(
    background = Color(0xFF000000),
    bar = Color(0xFF161618),
    theirs = Color(0xFF1C1C1E),
    accent = Color(0xFF0A84FF),
    text = Color(0xFFFFFFFF),
    secondary = Color(0xFF8D8D93),
    separator = Color(0xFF38383A),
    sendDisabled = Color(0xFF3A3A3C),
    avatarTop = Color(0xFFFF9F0A),
    avatarBottom = Color(0xFFFF375F),
)

val LocalPalette = staticCompositionLocalOf { LightPalette }

private val Body = TextStyle(fontSize = 17.sp)
private val Headline = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
private val Caption = TextStyle(fontSize = 12.sp)

@Composable
fun PorchlightTheme(content: @Composable () -> Unit) {
    val palette = if (isSystemInDarkTheme()) DarkPalette else LightPalette
    CompositionLocalProvider(LocalPalette provides palette, content = content)
}

@Immutable
data class Message(val id: Long, val text: String = "", val image: ImageBitmap? = null, val mine: Boolean)

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun ChatScreen() {
    val p = LocalPalette.current
    val context = LocalContext.current
    val messages = remember {
        mutableStateListOf(
            Message(0, "Are you back from the coast yet?", mine = false),
            Message(1, "Just got in. The light on the last morning was unreal.", mine = true),
            Message(2, "Send one! I want to see it.", mine = false),
        )
    }
    var nextId by remember { mutableLongStateOf(3) }
    val draft = rememberTextFieldState()
    var pending by remember { mutableStateOf<ImageBitmap?>(null) }
    val list = rememberLazyListState()

    // Item 0 is "Today", so the last message is at messages.size.
    LaunchedEffect(messages.size) { list.animateScrollToItem(messages.size) }

    fun send() {
        pending?.let { messages += Message(nextId++, image = it, mine = true) }
        val text = draft.text.toString().trim()
        if (text.isNotEmpty()) messages += Message(nextId++, text, mine = true)
        pending = null
        draft.clearText()
    }

    Column(Modifier.fillMaxSize().background(p.background).imePadding()) {
        Header()
        LazyColumn(
            state = list,
            modifier = Modifier.weight(1f).fillMaxWidth(),
            contentPadding = PaddingValues(start = 12.dp, end = 12.dp, bottom = 8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            item {
                BasicText(
                    "Today",
                    Modifier.fillMaxWidth().padding(top = 12.dp),
                    style = Caption.copy(color = p.secondary, textAlign = TextAlign.Center),
                )
            }
            items(messages, key = { it.id }) { Bubble(it) }
        }
        Row(
            Modifier.fillMaxWidth().background(p.bar).navigationBarsPadding()
                .padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.Bottom,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Column(
                Modifier.weight(1f)
                    .border(1.dp, p.separator, RoundedCornerShape(18.dp))
                    .padding(horizontal = 10.dp, vertical = 2.dp),
            ) {
                pending?.let {
                    Image(
                        it, contentDescription = "Attached photo", contentScale = ContentScale.Crop,
                        modifier = Modifier.padding(top = 8.dp).width(120.dp)
                            .height(120.dp * (it.height.toFloat() / maxOf(it.width, 1)).coerceAtMost(1.4f))
                            .clip(RoundedCornerShape(8.dp)),
                    )
                }
                BasicTextField(
                    state = draft,
                    modifier = Modifier.fillMaxWidth().heightIn(min = 36.dp, max = 156.dp)
                        .semantics { contentDescription = "Message" }
                        // Take a pasted or dropped image as an attachment.
                        .contentReceiver { content ->
                            if (!content.hasMediaType(MediaType.Image)) return@contentReceiver content
                            content.consume { item ->
                                val image = item.uri?.let { decode(context, it) }
                                if (image != null) pending = image
                                image != null
                            }
                        },
                    textStyle = Body.copy(color = p.text),
                    cursorBrush = SolidColor(p.accent),
                    lineLimits = TextFieldLineLimits.MultiLine(maxHeightInLines = 6),
                    decorator = { field ->
                        Box(Modifier.padding(vertical = 8.dp), contentAlignment = Alignment.CenterStart) {
                            if (draft.text.isEmpty()) BasicText("Message", style = Body.copy(color = p.secondary))
                            field()
                        }
                    },
                )
            }
            SendButton(enabled = draft.text.isNotEmpty() || pending != null, onClick = ::send)
        }
    }
}

@Composable
private fun Header() {
    val p = LocalPalette.current
    Row(
        Modifier.fillMaxWidth().background(p.bar).statusBarsPadding()
            .padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Box(
            Modifier.size(36.dp).clip(CircleShape)
                .background(Brush.verticalGradient(listOf(p.avatarTop, p.avatarBottom))),
            contentAlignment = Alignment.Center,
        ) {
            BasicText("S", style = Headline.copy(color = Color.White))
        }
        Column(verticalArrangement = Arrangement.spacedBy(1.dp)) {
            BasicText("Sam", style = Headline.copy(color = p.text))
            BasicText("Porchlight", style = Caption.copy(color = p.secondary))
        }
    }
}

@Composable
private fun Bubble(message: Message) {
    val p = LocalPalette.current
    val gutter = if (message.mine) Modifier.padding(start = 60.dp) else Modifier.padding(end = 60.dp)
    Row(
        Modifier.fillMaxWidth(),
        horizontalArrangement = if (message.mine) Arrangement.End else Arrangement.Start,
    ) {
        val image = message.image
        if (image != null) {
            val ratio = (image.height.toFloat() / maxOf(image.width, 1)).coerceAtMost(1.4f)
            Image(
                image, contentDescription = "Photo", contentScale = ContentScale.Crop,
                modifier = gutter.width(220.dp).height(220.dp * ratio).clip(RoundedCornerShape(18.dp)),
            )
        } else {
            BasicText(
                message.text,
                gutter.background(if (message.mine) p.accent else p.theirs, RoundedCornerShape(18.dp))
                    .padding(horizontal = 14.dp, vertical = 9.dp),
                style = Body.copy(color = if (message.mine) Color.White else p.text),
            )
        }
    }
}

/** An up arrow in a filled circle, like SF Symbols' arrow.up.circle.fill. */
@Composable
private fun SendButton(enabled: Boolean, onClick: () -> Unit) {
    val p = LocalPalette.current
    Box(
        Modifier.padding(bottom = 4.dp).size(32.dp).clip(CircleShape)
            .background(if (enabled) p.accent else p.sendDisabled)
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick)
            .semantics { contentDescription = "Send" },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.size(14.dp)) {
            val w = 2.4.dp.toPx()
            val top = Offset(size.width / 2, 0f)
            drawLine(Color.White, top, Offset(size.width / 2, size.height), w, StrokeCap.Round)
            drawLine(Color.White, top, Offset(size.width * 0.12f, size.height * 0.4f), w, StrokeCap.Round)
            drawLine(Color.White, top, Offset(size.width * 0.88f, size.height * 0.4f), w, StrokeCap.Round)
        }
    }
}

private fun decode(context: android.content.Context, uri: Uri): ImageBitmap? = runCatching {
    ImageDecoder.decodeBitmap(ImageDecoder.createSource(context.contentResolver, uri)) { decoder, info, _ ->
        decoder.isMutableRequired = false
        val w = info.size.width
        if (w > 1080) decoder.setTargetSize(1080, info.size.height * 1080 / w)
    }.asImageBitmap()
}.getOrNull()
