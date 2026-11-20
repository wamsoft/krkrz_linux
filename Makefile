# krkrz_linux — tools/krkrz_linux.py の薄いラッパー
#
#   make all        # build + stage + package (コンテナでビルド)
#   make build      # configure/build/install
#   make stage      # パッケージフォルダの組み立て
#   make package    # tar.gz 化
#   make deploy     # 携帯機 (hako-os) へ転送して起動 (arm64)
#   make native     # コンテナを使わずこのマシンでビルド (参考ビルド)
#   make clean
#
#   ARCH=arm64 を付けると aarch64 (Retroid Pocket Mini などの hako-os) 向けになる
#   (linux-config.json の arch を上書き。出力は build/linux-arm64/)
#     make all ARCH=arm64
#     make deploy ARCH=arm64
#
# 案件フォルダは環境変数 PROJECT_DIR (未設定ならこのリポジトリ = サンプル案件)。
# KRKRZ_BASE (krkrz_dev の親フォルダ) が必要。

PYTHON ?= python3
TOOL := $(PYTHON) $(dir $(abspath $(lastword $(MAKEFILE_LIST))))tools/krkrz_linux.py
ARCHOPT := $(if $(ARCH),--arch $(ARCH),)

.PHONY: all build stage package deploy native clean gen

all:
	$(TOOL) all $(ARCHOPT)

build:
	$(TOOL) build $(ARCHOPT)

stage:
	$(TOOL) stage $(ARCHOPT)

package:
	$(TOOL) package $(ARCHOPT)

deploy:
	$(TOOL) deploy $(ARCHOPT)

native:
	$(TOOL) all --native $(ARCHOPT)

gen:
	$(TOOL) gen $(ARCHOPT)

clean:
	$(TOOL) clean $(ARCHOPT)
