// Dumps a plain-text disassembly listing (address, function label, instruction, string/call refs).
// @category PS2Recomp

import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Data;
import ghidra.program.model.listing.Function;
import ghidra.program.model.listing.Instruction;
import ghidra.program.model.listing.InstructionIterator;
import ghidra.program.model.symbol.Reference;

import java.io.File;
import java.io.PrintWriter;

public class DumpListing extends GhidraScript {
    @Override
    public void run() throws Exception {
        File out = askFile("Choose output listing file", "Save");
        try (PrintWriter w = new PrintWriter(out)) {
            InstructionIterator it = currentProgram.getListing().getInstructions(true);
            while (it.hasNext()) {
                Instruction ins = it.next();
                Function f = getFunctionAt(ins.getAddress());
                if (f != null) {
                    w.println();
                    w.println("== " + f.getName() + " @ " + ins.getAddress());
                }
                StringBuilder notes = new StringBuilder();
                for (Reference ref : ins.getReferencesFrom()) {
                    Data data = getDataAt(ref.getToAddress());
                    if (data != null && data.hasStringValue()) {
                        notes.append(" ; \"").append(data.getDefaultValueRepresentation()).append('"');
                    } else {
                        Function target = getFunctionAt(ref.getToAddress());
                        if (target != null) {
                            notes.append(" ; -> ").append(target.getName());
                        } else if (!ref.getReferenceType().isFlow()) {
                            notes.append(" ; @").append(ref.getToAddress());
                        }
                    }
                }
                w.println(ins.getAddress() + "  " + ins + notes);
            }
        }
    }
}
