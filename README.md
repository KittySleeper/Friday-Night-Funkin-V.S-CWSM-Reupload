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
git clone https://github.com/autumniscoldlol/FNF-Vs-CWSM-Source-code.git
cd VS_CWSM_ENGINE_SOURCE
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

Double-click the `.exe` in the `bin` folder — it should launch.



## Licensing
Any additional code featured in this repository, and not present in Psych Engine, is licensed under the **GNU General Public License 3.0**. This means you can make use of the released executables for your FNF mod, free of any charges and compromises.

However, if you wish to incorporate any functionality from this project into your own engine, or make a fork of it for customization, you will be required to post your project's sources publicly under the GPL or a license compatible with it. This is for the sake of keeping code stuff free and open; but anything other than code is not affected by this.
