"""Independent ISA calculation for the unchanged copy/checksum image.

No DUT output, Vivado trace, or production decoder is used to form expectations.
The cycle schedule is the published AC1 contract (ALU forwarding; one load-use
bubble; IF-to-WB latency four cycles), separate from arithmetic evaluation.
"""
from pathlib import Path
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / "Vivado"


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def generate():
    pinned = json.loads((BASE/'source_manifest.json').read_text(encoding='utf-8'))
    assert pinned['baseline_commit']=='9475f210c7e567cb41f3856ff3bcebc6611ac991'
    for relative, sha in pinned['sha256'].items():
        assert digest(BASE/relative)==sha, f'Frozen Pre6 input changed: {relative}'
    source = BASE / "benchmarks/copy_checksum"
    im = [int(x, 16) for x in (source / "dut_im.mem").read_text().split()]
    mem = [int(x, 16) for x in (source / "dut_dm.mem").read_text().split()]
    regs, flags, wb, stores, loads = [0]*4, 0, [], [], []
    previous_load, previous_ex, bubbles = None, 0, []
    for pc, insn in enumerate(im):
        op, rd, rs, imm = insn >> 12, (insn >> 10) & 3, (insn >> 8) & 3, insn & 255
        sources = {4: {rd, rs}, 8: {rs}, 9: {rd, rs}}.get(op, set())
        if previous_load is not None and previous_load in sources:
            bubbles.append(previous_ex)
        ex = pc + 3 + len(bubbles)
        value = 0
        rf_we = cv_we = store = halt = 0
        if op == 1:
            value, rf_we = imm, 1
        elif op in (8, 9):
            offset = imm if imm < 128 else imm - 256
            addr = (regs[rs] + offset) & 65535
            assert 0 <= addr < 256, (pc, addr)
            if op == 8:
                value, rf_we = mem[addr], 1
                loads.append(dict(pc=pc, address=addr, data=value))
            else:
                value, store = regs[rd], 1
                mem[addr] = value
                stores.append(dict(pc=pc, cycle=ex+1, address=addr, data=value))
        elif op == 4:
            a, b = regs[rd], regs[rs]
            value, rf_we, cv_we = (a+b) & 65535, 1, 1
            carry = int(a+b >= 65536)
            overflow = int((a < 32768) == (b < 32768) and (value < 32768) != (a < 32768))
            flags = (flags & 4) | (carry << 1) | overflow
        elif op == 14:
            halt = 1
        else:
            raise ValueError(f"Unexpected instruction in checksum reference at {pc}: {insn:04x}")
        if rf_we:
            regs[rd] = value
        packet = pc | ((rd if rf_we else 0) << 20) | (value << 22)
        packet |= (flags << 38) | (cv_we << 43) | (rf_we << 41) | (store << 45) | (halt << 44)
        wb.append(dict(pc=pc, cycle=ex+2, packet=f"{packet:016x}", value=value, rf_we=rf_we))
        previous_load = rd if op == 8 else None
        previous_ex = ex
        if halt:
            break
    # Compare only meaningful fields against the independently archived oracle.
    archived = [int(x, 16) for x in (source / "selected_events.mem").read_text().split()]
    assert len(archived) == len(wb) == 35
    for row, old in zip(wb, archived):
        mask = ((1 << 6)-1) << 41 | 65535
        if row['rf_we']:
            mask |= (3 << 20) | (65535 << 22)
        if int(row['packet'], 16) & (1 << 43):
            mask |= 3 << 38
        assert (old & mask) == (int(row['packet'], 16) & mask), row
    assert regs == [0, 0x1232, 0, 0x20] and flags == 0
    assert bubbles == list(range(5, 51, 3))
    checker = (ROOT/'rtl/checksum_checker.sv').read_text()
    assert f"{sum(1 << c for c in bubbles):016x}" in checker, 'Stall mask differs from schedule'
    assert [r['cycle'] for r in stores] == list(range(8, 30, 3))
    assert [r['data'] for r in loads[:8]] == [r['data'] for r in loads[8:]]
    data = ROOT / "data"
    data.mkdir(parents=True, exist_ok=True)
    for name in ('dut_im.mem', 'dut_dm.mem'):
        (data/name).write_bytes((source/name).read_bytes())
    (data/'expected_wb.mem').write_text(''.join(f"{r['cycle']:02x}{r['packet']}\n" for r in wb), encoding='ascii')
    (data/'expected_store.mem').write_text(''.join(f"{r['cycle']:02x}{r['address']:04x}{r['data']:04x}\n" for r in stores), encoding='ascii')
    baseline = {p.name: digest(p) for p in (BASE/'rtl').glob('*') if p.suffix in ('.v', '.sv')}
    record = dict(program='copy_checksum', CPU='v1.6 AC1', ISA='v1.5',
                  expected=dict(C=55, N=35, S=16, R=0, stores=8, rf=regs, flags=flags, stop_pc=34),
                  wb=wb, stores=stores, loads=loads, stall_cycles=bubbles,
                  unchanged_rtl_sha256=baseline,
                  input_sha256={str(p.relative_to(ROOT.parent)): digest(p) for p in source.glob('*') if p.is_file()})
    (data/'reference.json').write_text(json.dumps(record, indent=2, ensure_ascii=False)+'\n', encoding='utf-8')
    print('REFERENCE_PASS: 35 ordered completions, 16 exact bubbles, 8 stores, 16 loads')
    return record


if __name__ == '__main__':
    generate()
