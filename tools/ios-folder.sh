#!/bin/sh
# EASが見にいく ios/ フォルダに、Xcodeのプロジェクトを作る
set -eu
rm -rf ios
mkdir ios
cp -R Nolift NoliftTests NoliftUITests project.yml ios/
cd ios
xcodegen generate
