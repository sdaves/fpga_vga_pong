#!/usr/bin/env python3
"""Translate Nand2Tetris VM code into Hack assembly.

Usage:
    VMTranslator.py <file.vm | directory>

When given a directory, every ``*.vm`` file in it is translated into a single
assembly file named ``<directory>/<directory>.asm`` (with bootstrap code that
calls ``Sys.init``). When given a single file, the output is placed next to it
as ``<file>.asm`` and no bootstrap code is emitted.
"""

from __future__ import annotations

import os
import sys

SEGMENT_POINTER = {
    "local": "LCL",
    "argument": "ARG",
    "this": "THIS",
    "that": "THAT",
}

COMPARISONS = {
    "eq": "JEQ",
    "gt": "JGT",
    "lt": "JLT",
}

BINARY_OPS = {
    "add": "D+M",
    "sub": "M-D",
    "and": "D&M",
    "or": "D|M",
}

UNARY_OPS = {
    "neg": "-M",
    "not": "!M",
}


class VMTranslator:
    def __init__(self, source_files: list[str], bootstrap: bool) -> None:
        self.source_files = source_files
        self.bootstrap = bootstrap
        self.lines: list[str] = []
        self.label_id = 0
        self.current_function: str | None = None
        self.current_file = ""

    def emit(self, *lines: str) -> None:
        self.lines.extend(lines)

    def new_label(self, prefix: str) -> str:
        self.label_id += 1
        return f"{prefix}${self.label_id}"

    def scoped(self, label: str) -> str:
        if self.current_function is None:
            raise ValueError(f"label {label!r} used outside of a function")
        return f"{self.current_function}${label}"

    def translate_file(self, path: str) -> None:
        self.current_file = os.path.splitext(os.path.basename(path))[0]
        with open(path, encoding="utf-8") as handle:
            for raw in handle:
                line = raw.split("//", 1)[0].strip()
                if line:
                    self.translate_command(line.split())

    def translate_command(self, parts: list[str]) -> None:
        command = parts[0]

        if command in BINARY_OPS:
            self.emit("@SP", "AM=M-1", "D=M", "A=A-1", f"M={BINARY_OPS[command]}")
        elif command in UNARY_OPS:
            self.emit("@SP", "A=M-1", f"M={UNARY_OPS[command]}")
        elif command in COMPARISONS:
            self.translate_comparison(COMPARISONS[command])
        elif command == "push":
            self.translate_push(parts[1], int(parts[2]))
        elif command == "pop":
            self.translate_pop(parts[1], int(parts[2]))
        elif command == "label":
            self.emit(f"({self.scoped(parts[1])})")
        elif command == "goto":
            self.emit(f"@{self.scoped(parts[1])}", "0;JMP")
        elif command == "if-goto":
            self.emit("@SP", "AM=M-1", "D=M", f"@{self.scoped(parts[1])}", "D;JNE")
        elif command == "function":
            self.translate_function(parts[1], int(parts[2]))
        elif command == "call":
            self.translate_call(parts[1], int(parts[2]))
        elif command == "return":
            self.translate_return()
        else:
            raise ValueError(f"unknown VM command: {' '.join(parts)}")

    def translate_comparison(self, jump: str) -> None:
        true_label = self.new_label("CMP_TRUE")
        end_label = self.new_label("CMP_END")
        self.emit(
            "@SP",
            "AM=M-1",
            "D=M",
            "A=A-1",
            "D=M-D",
            f"@{true_label}",
            f"D;{jump}",
            "@SP",
            "A=M-1",
            "M=0",
            f"@{end_label}",
            "0;JMP",
            f"({true_label})",
            "@SP",
            "A=M-1",
            "M=-1",
            f"({end_label})",
        )

    def translate_push(self, segment: str, index: int) -> None:
        if segment == "constant":
            self.emit(f"@{index}", "D=A")
        elif segment in SEGMENT_POINTER:
            self.emit(
                f"@{index}",
                "D=A",
                f"@{SEGMENT_POINTER[segment]}",
                "A=D+M",
                "D=M",
            )
        elif segment == "temp":
            self.emit(f"@{5 + index}", "D=M")
        elif segment == "pointer":
            self.emit(f"@{3 + index}", "D=M")
        elif segment == "static":
            self.emit(f"@{self.static_symbol(index)}", "D=M")
        else:
            raise ValueError(f"unknown segment: {segment}")

        self.emit("@SP", "A=M", "M=D", "@SP", "M=M+1")

    def translate_pop(self, segment: str, index: int) -> None:
        if segment in SEGMENT_POINTER:
            self.emit(
                f"@{index}",
                "D=A",
                f"@{SEGMENT_POINTER[segment]}",
                "D=D+M",
                "@R13",
                "M=D",
            )
        elif segment == "temp":
            self.emit(f"@{5 + index}", "D=A", "@R13", "M=D")
        elif segment == "pointer":
            self.emit(f"@{3 + index}", "D=A", "@R13", "M=D")
        elif segment == "static":
            self.emit(f"@{self.static_symbol(index)}", "D=A", "@R13", "M=D")
        else:
            raise ValueError(f"unknown segment: {segment}")

        self.emit("@SP", "AM=M-1", "D=M", "@R13", "A=M", "M=D")

    def static_symbol(self, index: int) -> str:
        return f"{self.current_file}.{index}"

    def translate_function(self, name: str, locals_count: int) -> None:
        self.current_function = name
        self.emit(f"({name})")
        if locals_count == 0:
            return

        loop_label = f"{name}$LOCALS"
        end_label = f"{name}$LOCALS_END"
        self.emit(
            f"@{locals_count}",
            "D=A",
            "@R13",
            "M=D",
            f"({loop_label})",
            "@R13",
            "D=M",
            f"@{end_label}",
            "D;JEQ",
            "@SP",
            "A=M",
            "M=0",
            "@SP",
            "M=M+1",
            "@R13",
            "M=M-1",
            f"@{loop_label}",
            "0;JMP",
            f"({end_label})",
        )

    def translate_call(self, name: str, args_count: int) -> None:
        return_label = self.new_label("RET")
        self.emit(f"@{return_label}", "D=A", "@SP", "A=M", "M=D", "@SP", "M=M+1")
        for pointer in ("LCL", "ARG", "THIS", "THAT"):
            self.emit(f"@{pointer}", "D=M", "@SP", "A=M", "M=D", "@SP", "M=M+1")

        self.emit(
            "@SP",
            "D=M",
            "@5",
            "D=D-A",
            f"@{args_count}",
            "D=D-A",
            "@ARG",
            "M=D",
            "@SP",
            "D=M",
            "@LCL",
            "M=D",
            f"@{name}",
            "0;JMP",
            f"({return_label})",
        )

    def translate_return(self) -> None:
        self.emit(
            "@LCL",
            "D=M",
            "@R13",  # R13 = frame
            "M=D",
            "@5",
            "A=D-A",
            "D=M",
            "@R14",  # R14 = return address
            "M=D",
            "@SP",
            "AM=M-1",
            "D=M",
            "@ARG",
            "A=M",
            "M=D",
            "@ARG",
            "D=M+1",
            "@SP",
            "M=D",
        )
        for pointer in ("THAT", "THIS", "ARG", "LCL"):
            self.emit("@R13", "AM=M-1", "D=M", f"@{pointer}", "M=D")
        self.emit("@R14", "A=M", "0;JMP")

    def translate_bootstrap(self) -> None:
        self.emit("@256", "D=A", "@SP", "M=D")
        self.translate_call("Sys.init", 0)

    def output(self) -> str:
        if self.bootstrap:
            self.translate_bootstrap()
        for path in self.source_files:
            self.translate_file(path)
        return "\n".join(self.lines) + "\n"


def collect_sources(target: str) -> tuple[list[str], bool]:
    if os.path.isdir(target):
        sources = sorted(
            os.path.join(target, name)
            for name in os.listdir(target)
            if name.endswith(".vm")
        )
        if not sources:
            raise SystemExit(f"no .vm files found in {target}")
        return sources, True
    if not os.path.isfile(target):
        raise SystemExit(f"no such file or directory: {target}")
    return [target], False


def output_path(target: str) -> str:
    if os.path.isdir(target):
        directory = os.path.normpath(target)
        return os.path.join(directory, os.path.basename(directory) + ".asm")
    return os.path.splitext(target)[0] + ".asm"


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    target = argv[1]
    sources, bootstrap = collect_sources(target)
    translator = VMTranslator(sources, bootstrap)
    asm = translator.output()

    destination = output_path(target)
    with open(destination, "w", encoding="utf-8") as handle:
        handle.write(asm)
    print(f"Translated {len(sources)} file(s) to {destination}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
