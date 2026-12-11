# Campaign objective baseline

The cells show original zero-based goal indices marked visible in the authored difficulty range, excluding explicitly inactive goals (V1). All 45 cells and all 141 goal field records match the imported databases. Mission scripts can change this list during startup or play. Track those dynamic checks and natural completion in the [parity backlog](THIEF2-PARITY-BACKLOG.md#7-campaign-wide-completion-matrix) and [compatibility records](COMPATIBILITY.md#original-campaign-order).

| Mission | Database | Normal | Hard | Expert |
| --- | --- | --- | --- | --- |
| Running Interference | `miss1.mis` | 0, 1, 5 | 0, 1, 3, 5 | 0, 1, 4, 5, 6 |
| Shipping… and Receiving | `miss2.mis` | 0, 4, 9 | 2, 5, 7, 9 | 2, 3, 6, 8, 9 |
| Framed | `miss4.mis` | 1, 4, 5, 6, 7 | 0, 2, 4, 5, 6, 7 | 0, 3, 4, 5, 6, 7 |
| Ambush! | `miss5.mis` | 0 | 0 | 0, 3 |
| Eavesdropping | `miss6.mis` | 0, 4, 9 | 0, 5, 7, 9 | 0, 6, 8, 9 |
| First City Bank and Trust | `miss7.mis` | 0, 1, 2, 3 | 0, 1, 2, 3 | 0, 1, 2, 3, 4 |
| Blackmail | `miss9.mis` | 0, 1, 3, 6 | 0, 1, 4, 6, 7 | 0, 1, 5, 6, 8 |
| Trace the Courier | `miss8.mis` | 0, 1 | 0, 1, 4 | 0, 1, 2, 5 |
| Trail of Blood | `miss10.mis` | 0, 1 | 0, 1 | 0, 1, 2 |
| Life of the Party | `miss11.mis` | 0, 1, 2, 4, 5, 6, 11 | 0, 1, 2, 4, 5, 7, 9, 11 | 0, 1, 2, 4, 5, 8, 10, 11 |
| Precious Cargo | `miss14.mis` | 0, 1, 2 | 0, 1, 2, 3 | 0, 1, 2, 3, 4, 9 |
| Kidnap | `miss15.mis` | 0, 1, 2 | 0, 1, 2 | 0, 1, 2, 4 |
| Casing the Joint | `miss12.mis` | 0, 4, 10, 11 | 0, 4, 5, 10, 11 | 0, 4, 6, 7, 10, 11 |
| Masks | `miss13.mis` | 0, 3, 6, 11 | 1, 3, 7, 9, 11 | 2, 3, 8, 10, 11 |
| Sabotage at Soulforge | `miss16.mis` | 0, 6, 7 | 0, 6, 7 | 0, 6, 7 |

The original Masks database defines goal 3's visibility and target and leaves its initial state to campaign setup. Its baseline indices include goal 3. The in-game journal, discovery, and Casing letter carryover require runtime tests.

Regenerate the machine-readable matrix and compare the resource tables using the [workspace audit commands](HANDOFF.md#comparing-original-objectives). The generated JSON includes original goal text and stays under `.local/`.
