// Creates functions at the given hex addresses (one per line) that Ghidra's auto-analysis missed,
// e.g. functions only reached through pointers. Run before ExportPS2Functions.java.
// @category PS2Recomp

import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;

import java.io.File;
import java.nio.file.Files;

public class AddFunctionStarts extends GhidraScript {
    @Override
    public void run() throws Exception {
        File list = askFile("Choose function start list", "Open");
        int created = 0, skipped = 0, failed = 0;
        for (String line : Files.readAllLines(list.toPath())) {
            line = line.trim();
            if (line.isEmpty()) {
                continue;
            }
            Address start = toAddr(Long.parseLong(line, 16));
            if (getFunctionContaining(start) != null) {
                skipped++;
                continue;
            }
            if (getInstructionAt(start) == null) {
                disassemble(start);
            }
            if (getInstructionAt(start) != null && createFunction(start, null) != null) {
                created++;
            } else {
                failed++;
            }
        }
        println("AddFunctionStarts: created=" + created + " skipped=" + skipped + " failed=" + failed);
    }
}
