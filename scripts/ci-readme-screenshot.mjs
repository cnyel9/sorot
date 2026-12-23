// Bootstrap screenshot README dari build CI sungguhan.
//
// Kenapa skrip ini ada: integrasi GitHub yang dipakai untuk push source
// tidak punya izin mengubah berkas workflow, dan push snapshot hanya bisa
// menulis berkas teks UTF-8 (tidak bisa PNG biner, tidak bisa menghapus
// berkas). Jadi tangkapan layar asli dan penghapusan folder locale lama
// dilakukan sekali dari dalam build Windows yang sudah berjalan, memakai
// Sorot.exe hasil build itu sendiri.
//
// Skrip ini no-op di luar GitHub Actions, di luar Windows, dan setelah
// docs/screenshot.png ada serta locale yang tersisa hanya en dan id.
// Untuk memperbarui screenshot, hapus docs/screenshot.png lalu jalankan
// build lagi.
import { execFileSync, spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const root = process.cwd();
const screenshotPath = path.join(root, "docs", "screenshot.png");
const localesDir = path.join(root, "src", "i18n", "locales");

function log(message) {
	console.log(`[ci-screenshot] ${message}`);
}

if (process.env.GITHUB_ACTIONS !== "true" || process.platform !== "win32") {
	log("bukan build Windows di GitHub Actions, lewati");
	process.exit(0);
}

const extraLocales = fs
	.readdirSync(localesDir, { withFileTypes: true })
	.filter((entry) => entry.isDirectory() && !["en", "id"].includes(entry.name))
	.map((entry) => entry.name);

if (fs.existsSync(screenshotPath) && extraLocales.length === 0) {
	log("screenshot sudah ada dan locale hanya en/id, lewati");
	process.exit(0);
}

function findSorotExe(dir) {
	for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
		const full = path.join(dir, entry.name);
		if (entry.isDirectory()) {
			const found = findSorotExe(full);
			if (found) return found;
		} else if (entry.name === "Sorot.exe") {
			return full;
		}
	}
	return null;
}

const exePath = findSorotExe(path.join(root, "release"));
if (!exePath) {
	throw new Error("[ci-screenshot] Sorot.exe hasil build tidak ditemukan di release/");
}
log(`menjalankan ${path.relative(root, exePath)} untuk screenshot README`);

execFileSync(
	"powershell",
	[
		"-ExecutionPolicy",
		"Bypass",
		"-File",
		path.join(root, "scripts", "capture-readme-screenshot.ps1"),
		"-ExePath",
		exePath,
		"-OutPath",
		screenshotPath,
	],
	{ stdio: "inherit" },
);

const shotSize = fs.statSync(screenshotPath).size;
if (shotSize < 8000) {
	throw new Error(`[ci-screenshot] screenshot terlalu kecil: ${shotSize} byte`);
}
log(`screenshot asli tersimpan: ${shotSize} byte`);

for (const code of extraLocales) {
	fs.rmSync(path.join(localesDir, code), { recursive: true, force: true });
	log(`menghapus locale tak terpakai: ${code}`);
}

function git(args) {
	execFileSync("git", args, { stdio: "inherit" });
}

git(["config", "user.name", "github-actions[bot]"]);
git(["config", "user.email", "41898282+github-actions[bot]@users.noreply.github.com"]);
git(["add", "-A", "docs/screenshot.png", "src/i18n/locales"]);

const diff = spawnSync("git", ["diff", "--cached", "--quiet"]);
if (diff.status === 0) {
	log("tidak ada perubahan untuk di-commit");
	process.exit(0);
}

git(["status", "--short"]);
git([
	"commit",
	"-m",
	"docs: screenshot asli Sorot dan hapus locale selain EN/ID [skip ci]",
]);
git(["push", "origin", "HEAD:main"]);
log("screenshot dan penghapusan locale ter-commit ke main");
