import 'dart:io';
import 'dart:ffi';
import 'package:llama_cpp_dart/llama_cpp_dart.dart';

void main() async {
  final libDir = "/home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Dean1/real/merged/scratch/build_llama_linux/bin";
  print("Pre-loading ggml libraries...");
  try {
    DynamicLibrary.open("$libDir/libggml-base.so");
    DynamicLibrary.open("$libDir/libggml-cpu.so");
    DynamicLibrary.open("$libDir/libggml.so");
  } catch (e) {
    print("Pre-load warning: $e");
  }

  print("Setting library path...");
  Llama.libraryPath = "$libDir/libllama.so";
  
  final modelPath = "/home/ntdpkg/Documents/hkvi/phan_tich_va_thiet_ke_phan_mem/Dean1/real/merged/models/google_gemma-3-1b-it-Q3_K_M.gguf";
  final modelParams = ModelParams()..nGpuLayers = 0..mainGpu = -1;
  final loadCommand = LlamaLoad(
    path: modelPath,
    modelParams: modelParams,
    contextParams: ContextParams()..nCtx = 512,
    samplingParams: SamplerParams(),
  );

  final llamaParent = LlamaParent(loadCommand);
  await llamaParent.init();

  final scope1 = await llamaParent.getScope();
  print('Scope 1: $scope1 (type: ${scope1.runtimeType})');
  
  final scope2 = await llamaParent.getScope();
  print('Scope 2: $scope2 (type: ${scope2.runtimeType})');

  await llamaParent.dispose();
}
