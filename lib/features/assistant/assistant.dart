import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../design/ui.dart';
import '../finance/domain/dates.dart';
import '../finance/domain/ledger.dart';
import '../finance/domain/money.dart';
import 'interpret.dart';
import 'qwen.dart';

class Assistant extends StatefulWidget {
  final Ledger book;
  final String currency;
  final Future<bool> Function(Bill, Frequency) edit;
  final Interpreter? interpreter;
  const Assistant(
    this.book,
    this.currency,
    this.edit, {
    super.key,
    this.interpreter,
  });
  @override
  State<Assistant> createState() => _AssistantState();
}

class _AssistantState extends State<Assistant> {
  final input = TextEditingController();
  final speech = SpeechToText();
  late final interpreter = widget.interpreter ?? Qwen();
  bool busy = false, listening = false, available = false;
  String result = '';
  @override
  void initState() {
    super.initState();
    check();
  }

  Future<void> check() async {
    try {
      final exists = await (await Qwen.file()).exists();
      if (mounted) setState(() => available = exists);
    } catch (_) {}
  }

  @override
  void dispose() {
    input.dispose();
    speech.cancel();
    if (!busy) interpreter.close();
    super.dispose();
  }

  Future<void> ask() async {
    if (input.text.trim().isEmpty || busy) return;
    setState(() {
      busy = true;
      result = '';
    });
    final text = input.text;
    var intent = '';
    try {
      intent = await interpreter.classify(text);
      available = true;
    } catch (_) {
      available = false;
    }
    if (!mounted) {
      await interpreter.close();
      return;
    }
    final reply = answer(
      text,
      intent,
      widget.book,
      DateTime.now(),
      widget.currency,
    );
    setState(() {
      busy = false;
      result = reply.text;
    });
    if (reply.bill != null) await widget.edit(reply.bill!, reply.frequency);
  }

  Future<void> dictate() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }
    try {
      if (Platform.isAndroid &&
          await const MethodChannel('soma/speech')
                  .invokeMethod<bool>('local') !=
              true) {
        throw StateError('offline');
      }
      if (!await speech.initialize(
        onError: (_) {
          if (mounted) {
            setState(() {
              listening = false;
              result = S.voiceError;
            });
          }
        },
        onStatus: (s) {
          if (mounted) setState(() => listening = s == 'listening');
        },
      )) {
        throw StateError('unsupported');
      }
      await speech.listen(
        listenOptions: SpeechListenOptions(onDevice: true, localeId: 'pt_BR'),
        onResult: (r) {
          if (mounted) setState(() => input.text = r.recognizedWords);
        },
      );
    } catch (_) {
      if (mounted) setState(() => result = S.voiceError);
    }
  }

  Future<void> image() async {
    final reader = TextRecognizer();
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (photo == null) return;
      final receipt = await reader.processImage(
        InputImage.fromFilePath(photo.path),
      );
      final total = RegExp(
        r'(?:total|valor)[^\d\n]{0,16}([\d.]+,\d\d)\b',
        caseSensitive: false,
      ).allMatches(receipt.text).toList();
      final dates = RegExp(r'\b\d{2}/\d{2}/\d{4}\b')
          .allMatches(receipt.text)
          .toList();
      final value = total.length == 1 ? parseCents(total.single[1]!) : null;
      final date = dates.length == 1
          ? parseDate(dates.single[0]!, DateTime.now())
          : null;
      if (!mounted) return;
      final reviewedDate = date ?? await pickDate(context, day(DateTime.now()));
      if (!mounted || reviewedDate == null) return;
      setState(() => result = S.reviewImage);
      await widget.edit(
        Bill('', value ?? 0, reviewedDate, currency: widget.currency),
        Frequency.once,
      );
    } catch (_) {
      if (mounted) setState(() => result = S.imageError);
    } finally {
      await reader.close();
    }
  }

  @override
  Widget build(BuildContext context) => stack(S.assistant, [
    label(context, available ? S.modelOn : S.modelOff),
    field(S.question, input, hint: S.hint),
    Wrap(
      children: [
        textAction(
          onPressed: busy ? null : dictate,
          title: listening ? S.close : S.voice,
        ),
        textAction(onPressed: busy ? null : image, title: S.image),
      ],
    ),
    if (busy) const LoadingIndicator(linear: true),
    if (result.isNotEmpty) AppText(result, style: Type.lead),
    primary(S.ask, busy ? null : ask, accent: true),
  ]);
}
