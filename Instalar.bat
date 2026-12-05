@echo off
chcp 65001 >nul
title Instalar o Nós
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\instalar.ps1"
