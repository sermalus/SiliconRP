<p align="center">
  <img src="assets/banner.png" alt="Silicon" width="100%" />
</p>

<h1 align="center">SiliconRP</h1>

<p align="center">
  <strong>Pine Ridge Road, 1994</strong> — сюжетный Garry's Mod RP для 8 игроков.<br/>
  Тихий лесной тупик в Орегоне, 5 игровых дней, проводные телефоны, радио и ТВ-эфиры, выездной Supply Truck и фольклорный монстр.
</p>

---

## Установка (хост, Windows)

Закрой Garry's Mod и выполни в PowerShell:

```powershell
irm https://raw.githubusercontent.com/sermalus/SiliconRP/main/install_urp.ps1 | iex
```

Скрипт устанавливает `silicon_rp`, `summerpark_atmosphere`, карту `gm_summerpark.bsp` и движок `SiliconUI`.

> **Игрокам (Windows / Linux)** ставить RP-аддон не нужно — код приходит с хоста, а карта, звуки, материалы и шрифты подтягиваются из [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3859745324) и зависимостей автоматически.

## SiliconUI (опционально)

Windows:
```powershell
irm https://raw.githubusercontent.com/sermalus/SiliconUI/main/installers/install.ps1 | iex
```

Linux:
```sh
curl -fsSL https://raw.githubusercontent.com/sermalus/SiliconUI/main/installers/install.sh | sh
```

## Ресурсы

- [Контент-пак в Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3859745324)
- [Релизы](https://github.com/sermalus/SiliconRP/releases) — актуальный `Pine Ridge Road, 1994` и архивный `Operation Polar Night`
