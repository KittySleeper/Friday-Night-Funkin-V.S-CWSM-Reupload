# ⚡ Joltia Engine ⚡ 
JOLTIA Engine is a customized fork of Psych Engine 0.6.3, enhanced with features from Vs. Selever 2.0 and a growing list of new additions. It's built for creating Friday Night Funkin' mods with more flexibility, features, and long-term potential than the original base.

While some code was initially forked during early work on projects like Funk Guys, JOLTIA Engine is not affiliated with or officially used in those projects. This repository serves solely as a foundation for general FNF engine development, independent of any specific mod or game.

# Main Developers!

### Joltia
Our Main Ideas Woman and Cutie

"Did you even read the wiki?" -Joltia
### Gearybeer
Developer who can barely use haxe but knows just enough to move stuff along. 
also makes the compiles.

"How the fuck did I get here?" -Gearybeer
### Moxie!!
Small cutie and dev

"I've like told you this 3 times now" - Moxie
### XDMONSTER
helps with the Github

"I'm Crying." - Xd
# Discord Server! 
https://discord.gg/9p4ZkKCW4H

Please report any bugs or features you want to see

## Features from Dragshots Psych Engine XTended Mod
### origanaly from Psych 0.5.2-xt:
* Automatic loading of dialogues in Story Mode
* Custom dialogue sounds (`sounds/dialogue/{character}.ogg`) used by default in dialogues
* Localization support for in-game dialogues
* Extended character set for the bitmap font
* Random chance for an alternate menu background (`images/menuBGAlt.png` and `images/menuDesatAlt.png`)
* Custom intro text lists in the mods' data folder
* Tweaks in the Lua scripting API
* Fixes and improvements for the Lua runtime, including callback functions that can be sent from your script to be called once a timer or tween has finished, instead of relying on external events.
* Lua scripting support for custom game states. You can place Lua scripts with the right name in `mods/states/` in order to replace existing states (main menu, free play, story mode, etc.) or make completely new ones.
> **Note:** You may check the [wiki](https://github.com/DragShot/fnf-psych-engine-xt/wiki) for more information about these features and how to use them.


# ✨ Upcoming Goodies in Joltia Engine! :3

This engine isn’t just vibing — it’s *evolving*. Here’s a lil’ peek at the fun features currently being cooked up (or dreamed up late at night while sleep-deprived and listening to breakcore).

### 🎨 Fancy Visuals & Menu Glow-ups

* Animated title screen backgrounds!! (moving pixels go brr)
* Parallax scrolling menus for that ~~depth~~ effect owo
* Theme colors that change depending on time or mood (or mod!)
* Animated cursors ‘cause why not make everything wiggle a bit
* Custom splash logo support so your mod can say hi its own way :3

### 🧠 Big Brain Modding Stuff

* Lua preloader hooks (speedy mod stuff!)
* Global `init.lua` files to share the smarts across your mod
* Define totally custom UI screens with Lua (menu go whoosh)
* Hot-reload Lua so you don’t have to keep relaunching 😤

### 🔊 Audio Ear Candy

* Pitch & BPM toggle for ultra fast or slowmo memes
* Custom title/menu music per mod (add your vibe 🎶)
* Jukebox menu so you can bop to unlocked tracks mid-game

### 🎮 Gameplay & Chart Shenanigans

* Customizable note skins (‘cause pink arrows go hard)
* Stage editor!! Draggy-droppy background makin’ fun
* Chart randomizer & practice mode for true gamerz
* Input replays so you can watch your misses in HD 💔
* Accuracy heatmap to show where your skill lives (or died)

### 🛠️ Misc Magic & QOL

* Mod downloader (pulls mods straight from the void... or GitHub)
* Splash screen skip so you can get to the bangers faster
* Launch arguments for advanced players (`--song=woah` energy)
* Fully rebindable controls (even for that one friend who uses DFGK)

---

This list will grow, wiggle, and sparkle over time ✨
Got a silly idea? Wanna add your own sparkle? Feel free to fork or contribute uwu
# Building
If you want to build a copy of this engine by yourself with fedora, here's what you need:

### ✅ Step 1: Install Required Packages

Open a terminal and run:

```bash
sudo dnf install git wget tar nodejs npm gcc-c++ make
```

> You don’t need VS Code unless you want to edit code. This is just for building.

---

### 🔧 Step 2: Install Haxe 4.3.7

Joltia requires **Haxe 4.3.7**, since 4.2.5 is too outdated.

```bash
wget https://github.com/HaxeFoundation/haxe/releases/download/4.3.7/haxe-4.3.7-linux64.tar.gz
tar -xvzf haxe-4.3.7-linux64.tar.gz
sudo cp -r haxe-4.3.7-linux64/* /usr/local/
```

Test it:

```bash
haxe --version
# Should say 4.3.7
```

Then:

```bash
haxelib setup
```

(Press Enter to accept default folder.)

---

### 📦 Step 3: Clone and Set Up the Engine

```bash
git clone https://github.com/JoltiaDev/JOLTIA_ENGINE_SOURCE.git
cd JOLTIA_ENGINE_SOURCE
```

Install Haxe libs:

```bash
haxelib --global install hmm
haxelib --global install hxCodec 2.5.1
haxelib run hmm install
```

If `hmm` isn’t recognized, try:

```bash
haxelib install hmm
haxelib run hmm install
```

---

### 🏗️ Step 4: Install Lime + OpenFL

```bash
haxelib install lime
haxelib install openfl
haxelib run lime setup
haxelib run openfl setup
```

Make sure `neko` is installed too:

```bash
haxelib install neko
```

---

### 🚀 Step 5: Build for Linux

Now you're ready:

```bash
lime build linux
```

This will create the binary in:

```
export/release/linux/bin/
```

---

### 📁 Optional: Make a Release Package

```bash
cd export/release/linux/bin/
tar -czvf Joltia_Engine_Bazzite.tar.gz *
```
### Binbows (the worst one) 
Here’s a **step-by-step guide** to compiling the **Joltia Engine on Windows**, assuming it’s your first time setting it up. You'll only need to do the setup once — after that, compiling is just one command.

---

## ✅ Step 1: Install the Required Tools

### 🔧 1. **Haxe 4.3.7**

* Download from: [https://github.com/HaxeFoundation/haxe/releases/tag/4.3.7](https://github.com/HaxeFoundation/haxe/releases/tag/4.3.7)
* Extract the zip.
* Add the extracted `haxe` folder to your **PATH**:

  * Control Panel → System → Environment Variables → Add to `Path`
  * Example: `C:\haxe-4.3.7`

### 📦 2. **Visual Studio Build Tools 2019**

* Download from: [https://visualstudio.microsoft.com/visual-cpp-build-tools/](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
* Install these **only**:

  * ✅ MSVC v142 - VS 2019 C++ x64/x86 build tools
  * ✅ Windows 10 SDK (10.0.17763.0)

### 💻 3. **Git**

* [https://git-scm.com/](https://git-scm.com/)

---

## 🔁 Step 2: Clone the Engine

Open a terminal (PowerShell or CMD) and run:

```bash
git clone https://github.com/JoltiaDev/JOLTIA_ENGINE_SOURCE.git
cd JOLTIA_ENGINE_SOURCE
```

---

## 📦 Step 3: Install Haxe Libraries

```bash
haxelib --global install hmm
haxelib --global install hxCodec 2.5.1
haxelib run hmm install

haxelib install lime
haxelib install openfl
haxelib run lime setup
haxelib run openfl setup
haxelib install neko
```

---

## 🛠️ Step 4: Compile It

Once all dependencies are in:

```bash
lime build windows
```

If everything’s set up correctly, the engine will compile and output to:

```
export\release\windows\bin\
```

You’ll find your executable in there.

---

## 🧪 Test Run

Double-click the `.exe` in the `bin` folder — it should launch your custom Joltia Engine!

---



## 🛠️ JOLTIA Engine Compilation FAQ (Fedora Edition)

### ❓ Q1: Why am I getting `No such file or directory` for `discord-rpc.cpp`, even though it's there?

**A:** You likely had the directory structure messed up. Some files were inside `lib/discord-rpc/src/discord-rpc-master/src/` instead of directly in `lib/discord-rpc/src/`. You needed to **move the .cpp and .h files** to the correct location:

```bash
mv lib/discord-rpc/src/discord-rpc-master/src/*.cpp lib/discord-rpc/src/
mv lib/discord-rpc/src/discord-rpc-master/include/* lib/discord-rpc/include/
```

---

### ❓ Q2: I fixed that, but now it says `rapidjson/document.h: No such file or directory`. Where’s RapidJSON?

**A:** RapidJSON wasn’t bundled with the repo. You had to download it manually and **point the compiler to it.**
You downloaded it to:

```
/home/bazzite/rapidjson-1.1.0/include/
```

Then you needed to add that include path. One way was to **export `CFLAGS`** or add the path in your `project.xml` or `Build.xml`.

---

### ❓ Q3: I’m still getting an error inside `document.h` about "assignment of read-only member".

**A:** That’s a known RapidJSON bug if used with compilers that don’t support assigning `const` members. It’s likely caused by:

* Using an older or incompatible compiler.
* Or code that’s not supposed to modify `GenericStringRef`.

**Fix Options:**

* Try using a newer version of RapidJSON (if not already).
* Or patch `document.h` manually to remove the assignment operator if you don't need it.

---

### ❓ Q4: How do I install all the required libraries easily?

**A:** Use this single command to install everything via `haxelib`:

```bash
haxelib install flixel 5.6.1 && \
haxelib install flixel-addons 3.2.2 && \
haxelib install flixel-tools 1.5.1 && \
haxelib install hxvlc 2.0.1 && \
haxelib install lime 8.1.2 && \
haxelib install openfl 9.3.3 && \
haxelib install tjson 1.4.0 && \
haxelib install hxdiscord_rpc 1.2.4 && \
haxelib install hxcpp-debug-server 1.2.4 && \
haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e && \
haxelib git linc_luajit https://github.com/superpowers04/linc_luajit.git && \
haxelib git funkin.vis https://github.com/FunkinCrew/funkVis 22b1ce089dd924f15cdc4632397ef3504d464e90 && \
haxelib git grig.audio https://gitlab.com/haxe-grig/grig.audio.git cbf91e2180fd2e374924fe74844086aab7891666
```

---

### ❓ Q5: Why does `mv` keep yelling at me about `cannot stat` or `directory not empty`?

**A:** That means the path or files you're trying to move/copy aren't found or the destination already has files. Double-check:

* You're in the correct folder.
* You’re using the correct wildcards (`*`).
* You're not overwriting existing folders without intent.

---

### ❓ Q6: How do I compile the project now?

**A:** Assuming all dependencies are installed and folder structure is correct:

```bash
lime build windows  # or linux/mac depending on your OS
```





## Licensing
Any additional code featured in this repository, and not present in Psych Engine, is licensed under the **GNU General Public License 3.0**. This means you can make use of the released executables for your FNF mod, free of any charges and compromises.

However, if you wish to incorporate any functionality from this project into your own engine, or make a fork of it for customization, you will be required to post your project's sources publicly under the GPL or a license compatible with it. This is for the sake of keeping code stuff free and open; but anything other than code is not affected by this.
