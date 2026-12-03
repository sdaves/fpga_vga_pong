FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Install open-source iCE40 FPGA tools, Java (for Nand2Tetris CLI tools), and utilities
RUN apt-get update && apt-get install -y \
    yosys \
    nextpnr-ice40 \
    fpga-icestorm \
    openjdk-21-jre-headless \
    curl \
    unzip \
    make \
    git \
    && rm -rf /var/lib/apt/lists/*


ENV PATH="/opt/nand2tetris/tools:${PATH}"
