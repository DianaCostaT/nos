@echo off
chcp 65001 >nul
title Desinstalar o Nós
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0app\desinstalar.ps1"
