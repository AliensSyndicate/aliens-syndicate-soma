import 'dart:io';

import 'package:llamadart/llamadart.dart';
import 'package:path_provider/path_provider.dart';

abstract interface class Interpreter {
  Future<String> classify(String text);
  Future<void> close();
}

class Qwen implements Interpreter {
  static const filename = 'bruci-qwen.gguf';
  LlamaEngine? _engine;
  static Future<File> file() async =>
      File('${(await getApplicationSupportDirectory()).path}/$filename');
  Future<void> load() async {
    final model = await file();
    if (!await model.exists() || await model.length() != 491400032) {
      throw const FormatException();
    }
    _engine ??= await LlamaEngine.load(
      LlamaModel(ModelSource.path(model.path)),
      params: const ModelParams(
        contextSize: 1024,
        numberOfThreads: 4,
        numberOfThreadsBatch: 4,
        device: ComputeDevice.cpu,
        gpuLayers: 0,
      ),
    );
  }

  @override
  Future<String> classify(String text) async {
    if (text.length > 300) throw const FormatException();
    await load();
    final output = await _engine!.create(
      [
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.system,
          text: 'Classify the question into one of: gasto, recebido, pendente, vencimentos, maior, previsao, adicionar, outro. Output only the label.',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.user,
          text: 'Quanto recebi em dezembro?',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.assistant,
          text: 'recebido',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.user,
          text: 'Quanto falta pagar?',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.assistant,
          text: 'pendente',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.user,
          text: 'Quanto gastei em janeiro?',
        ),
        const LlamaChatMessage.fromText(
          role: LlamaChatRole.assistant,
          text: 'gasto',
        ),
        LlamaChatMessage.fromText(role: LlamaChatRole.user, text: text),
      ],
      params: const GenerationParams(
        temp: 0,
        maxTokens: 8,
        grammar: 'root ::= "gasto" | "recebido" | "pendente" | "vencimentos" | "maior" | "previsao" | "adicionar" | "outro"',
      ),
    ).text();
    return output.trim().toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  }

  @override
  Future<void> close() async {
    await _engine?.dispose();
    _engine = null;
  }
}
