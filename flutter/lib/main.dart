import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const PorchlightApp());

class Palette {
  const Palette({
    required this.background,
    required this.bar,
    required this.theirs,
    required this.accent,
    required this.text,
    required this.secondary,
    required this.separator,
    required this.sendDisabled,
    required this.avatarTop,
    required this.avatarBottom,
  });

  final Color background, bar, theirs, accent, text, secondary, separator, sendDisabled, avatarTop, avatarBottom;

  static const light = Palette(
    background: Color(0xFFFFFFFF),
    bar: Color(0xFFF9F9F9),
    theirs: Color(0xFFF2F2F7),
    accent: Color(0xFF007AFF),
    text: Color(0xFF000000),
    secondary: Color(0xFF8A8A8E),
    separator: Color(0xFFC6C6C8),
    sendDisabled: Color(0xFFC7C7CC),
    avatarTop: Color(0xFFFF9500),
    avatarBottom: Color(0xFFFF2D55),
  );

  static const dark = Palette(
    background: Color(0xFF000000),
    bar: Color(0xFF161618),
    theirs: Color(0xFF1C1C1E),
    accent: Color(0xFF0A84FF),
    text: Color(0xFFFFFFFF),
    secondary: Color(0xFF8D8D93),
    separator: Color(0xFF38383A),
    sendDisabled: Color(0xFF3A3A3C),
    avatarTop: Color(0xFFFF9F0A),
    avatarBottom: Color(0xFFFF375F),
  );
}

const _body = TextStyle(fontSize: 17, height: 1.3);
const _headline = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
const _caption = TextStyle(fontSize: 12);

class Message {
  Message.text(this.text, {required this.mine})
      : image = null,
        ratio = 1;
  Message.image(this.image, this.ratio)
      : text = '',
        mine = true;

  final String text;
  final Uint8List? image;
  final double ratio;
  final bool mine;
}

class PorchlightApp extends StatelessWidget {
  const PorchlightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Porchlight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light, splashFactory: NoSplash.splashFactory),
      darkTheme: ThemeData(brightness: Brightness.dark, splashFactory: NoSplash.splashFactory),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messages = <Message>[
    Message.text('Are you back from the coast yet?', mine: false),
    Message.text('Just got in. The light on the last morning was unreal.', mine: true),
    Message.text('Send one! I want to see it.', mine: false),
  ];
  final _draft = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _draft.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _append(Message m) {
    setState(() => _messages.add(m));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _send() {
    final text = _draft.text.trim();
    if (text.isEmpty) return;
    _draft.clear();
    _append(Message.text(text, mine: true));
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1080);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final decoded = await decodeImageFromList(bytes);
    final ratio = math.min(decoded.height / math.max(decoded.width, 1), 1.4);
    _append(Message.image(bytes, ratio));
  }

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final p = dark ? Palette.dark : Palette.light;
    final insets = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: p.background,
        body: Column(
          children: [
            _Header(p: p, top: insets.top),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                itemCount: _messages.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text('Today', textAlign: TextAlign.center, style: _caption.copyWith(color: p.secondary)),
                    );
                  }
                  return _Bubble(message: _messages[i - 1], p: p);
                },
              ),
            ),
            _Composer(
              p: p,
              bottom: insets.bottom,
              controller: _draft,
              onSend: _draft.text.trim().isEmpty ? null : _send,
              onPhoto: _pickPhoto,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.p, required this.top});

  final Palette p;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: p.bar,
      padding: EdgeInsets.fromLTRB(16, top + 10, 16, 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p.avatarTop, p.avatarBottom],
              ),
            ),
            child: Text('S', style: _headline.copyWith(color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sam', style: _headline.copyWith(color: p.text)),
              const SizedBox(height: 1),
              Text('Porchlight', style: _caption.copyWith(color: p.secondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.p});

  final Message message;
  final Palette p;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final Widget content;
    if (m.image != null) {
      content = Semantics(
        label: 'Photo',
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.memory(m.image!,
              width: 220, height: 220 * m.ratio, fit: BoxFit.cover, excludeFromSemantics: true),
        ),
      );
    } else {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: m.mine ? p.accent : p.theirs,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(m.text, style: _body.copyWith(color: m.mine ? Colors.white : p.text)),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: m.mine ? 60 : 0, right: m.mine ? 0 : 60),
      child: Align(alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft, child: content),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.p,
    required this.bottom,
    required this.controller,
    required this.onSend,
    required this.onPhoto,
  });

  final Palette p;
  final double bottom;
  final TextEditingController controller;
  final VoidCallback? onSend;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: p.bar,
      padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _RoundButton(
            label: 'Photo library',
            color: p.secondary,
            onTap: onPhoto,
            child: const Icon(Icons.add, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 36, maxHeight: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: p.separator),
                borderRadius: BorderRadius.circular(18),
              ),
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 6,
                cursorColor: p.accent,
                style: _body.copyWith(color: p.text),
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Message',
                  hintStyle: _body.copyWith(color: p.secondary),
                  border: InputBorder.none,
                  isCollapsed: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _RoundButton(
            label: 'Send',
            color: onSend == null ? p.sendDisabled : p.accent,
            onTap: onSend,
            child: const Icon(Icons.arrow_upward_rounded, size: 20, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.label, required this.color, required this.onTap, required this.child});

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: child,
          ),
        ),
      ),
    );
  }
}
