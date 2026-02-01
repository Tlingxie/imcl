# iMCL - iOS JVM for Minecraft

A Swift-based Java Virtual Machine implementation for running JAR files on iOS.

## Project Status

✅ **Phase 1 Complete**: Project setup and compilation working

## Features

- ✅ Swift-based JVM core
- ✅ JAR file parser with ZIP/DEFLATE support
- ✅ Class file parser (constant pool, basic metadata)
- ✅ Bytecode interpreter (~50 opcodes)
- ✅ Basic standard library stubs
- ✅ iOS SwiftUI interface with file picker and console
- ⏳ Full bytecode instruction set
- ⏳ Complete standard library
- ⏳ HMCL-specific features

## Requirements

- Xcode 15.0+
- iOS 17.0+
- Swift 5.0+

## Building

```bash
cd /Users/xietianling/imcl
open imcl.xcodeproj
# Build with Cmd+B or run on simulator with Cmd+R
```

Or build from command line:

```bash
xcodebuild -project imcl.xcodeproj -scheme imcl \
    -destination 'generic/platform=iOS Simulator' \
    -configuration Debug build
```

## Usage

1. Build and run the app on iOS Simulator
2. Tap "Select" to choose a JAR file
3. Tap "Run" to execute the main class
4. View execution logs in the console

## Architecture

```
┌─────────────────────────────────────────┐
│           iOS App (SwiftUI)             │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐    │
│  │      Views & UI Layer           │    │
│  │  ContentView, ConsoleView       │    │
│  └─────────────────────────────────┘    │
│  ┌─────────────────────────────────┐    │
│  │      JVM Core                   │    │
│  │  SimpleJVM - Main orchestrator  │    │
│  │  BytecodeInterpreter            │    │
│  │  ClassLoader & ClassFileParser  │    │
│  │  JARFileParser (ZIP support)    │    │
│  └─────────────────────────────────┘    │
│  ┌─────────────────────────────────┐    │
│  │      Runtime Support            │    │
│  │  JavaClass, JavaMethod, Frame   │    │
│  │  Heap, MethodArea, Runtime      │    │
│  └─────────────────────────────────┘    │
│  ┌─────────────────────────────────┐    │
│  │      Standard Library Stubs     │    │
│  │  java.lang.*, java.io.*         │    │
│  └─────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

## File Structure

```
imcl/
├── imcl.xcodeproj/          # Xcode project
├── imclApp.swift            # App entry point
├── Views.swift              # Main UI
├── ConsoleView.swift        # Console output view
├── FileManagerViewModel.swift # File management
├── SimpleJVM.swift          # JVM orchestrator
├── BytecodeInterpreter.swift # Bytecode execution
├── ClassLoader.swift        # Class loading & parsing
├── JARFile.swift            # JAR/ZIP parser
├── JavaClass.swift          # Class/method structures
├── JVMValues.swift          # Value types & runtime
├── StandardLibraries.swift  # Std library stubs
├── TypeAliases.swift        # Type definitions
└── Assets.xcassets/         # App assets
```

## Limitations

This is a proof-of-concept JVM. Not all Java features are supported:

- Limited bytecode instructions (~50 of ~200)
- No JIT compilation (interpreted only)
- Minimal standard library
- No garbage collection
- No reflection or annotations
- No threading support

Running HMCL requires significantly more implementation work.

## License

MIT License
