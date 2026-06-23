import 'dart:developer';
import 'package:llama_cpp_dart/llama_cpp_dart.dart';
import 'dart:mirrors';

void main() {
  final classMirror = reflectClass(LlamaParent);
  print('--- LlamaParent Methods ---');
  for (final decl in classMirror.declarations.values) {
    if (decl is MethodMirror) {
      print('${decl.simpleName}: ${decl.parameters.map((p) => p.simpleName).toList()}');
    }
  }
}
