// Patches a Windows PE executable's icon group(s) with a custom .ico file
// BEFORE Godot embeds the .pck payload, keeping embed_pck 100% intact.
// Usage: NODE_PATH=/tmp/resedit-tool/node_modules node scripts/patch_win_icon.cjs <exe_path> <ico_path>

const fs = require("node:fs");
const ResEdit = require("resedit");

const [exePath, icoPath] = process.argv.slice(2);
if (!exePath || !icoPath) {
	console.error("Usage: node scripts/patch_win_icon.cjs <exe_path> <ico_path>");
	process.exit(1);
}

const exeData = fs.readFileSync(exePath);
const icoData = fs.readFileSync(icoPath);

const exe = ResEdit.NtExecutable.from(exeData, { ignoreCert: true });
const res = ResEdit.NtExecutableResource.from(exe);

const iconFile = ResEdit.Data.IconFile.from(icoData);
const existingGroups = ResEdit.Resource.IconGroupEntry.fromEntries(res.entries);

if (existingGroups.length > 0) {
	for (const group of existingGroups) {
		ResEdit.Resource.IconGroupEntry.replaceIconsForResource(
			res.entries,
			group.id,
			group.lang,
			iconFile.icons.map((item) => item.data)
		);
	}
} else {
	ResEdit.Resource.IconGroupEntry.replaceIconsForResource(
		res.entries,
		1,
		1033,
		iconFile.icons.map((item) => item.data)
	);
}

res.outputResource(exe);
const outBuf = Buffer.from(exe.generate());
fs.writeFileSync(exePath, outBuf);
console.log(`Patched Windows icon into ${exePath} (${existingGroups.length || 1} icon group(s)).`);
