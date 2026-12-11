# XDG toplevel tag replay triage

The XDG shell and toplevel-tag product replayed all 295 matching archived inputs, with six pilot corpus inputs and 289 extended corpus inputs. No targeted program mentions the interface. The 1,236 connection verdicts include 275 consistent, 957 inconclusive and four inherited divergences. The XDG-only baseline has 272 consistent, 960 inconclusive and the same four divergent verdicts. The three prefixes newly explained are [01590](../programs-all/01590.wlfz), [03414](../programs-all/03414.wlfz) and [04247](../programs-all/04247.wlfz). Replay had no tool failures, no confirmed compositor deviations for this protocol and no model bugs retained as findings. [Replay](../runs/phase3-toplevel-tag-worker/replay-final.tsv) · [Baseline](../runs/phase3-toplevel-tag-worker/baseline.tsv)

## Findings

| Key | Class | Evidence |
| --- | --- | --- |
| `toplevel-tag/empty-metadata` | Protocol gap | `04247` sends two empty tag strings and receives a confirmed roundtrip. `03825` sends an empty description and a replacement before its next confirmed roundtrip. Neither prefix contains a tag-related error. The wire cannot distinguish retention, clearing or an ignored empty value. [04247 recording](../runs/pilot/programs-all/04247/repro.log) · [03825 recording](../runs/pilot/programs-all/03825/repro.log) · [XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L48) |

## Clause coverage

| Clause, with the `xdg_toplevel_tag_manager_v1` prefix | Confirmed rows | Programs |
| --- | ---: | ---: |
| `bind.manager` | 13 | 12 |
| `destroy.keep_metadata` | 3 | 3 |
| `set_toplevel_tag.set` | 12 | 4 |
| `set_toplevel_description.set` | 12 | 4 |
| `set.invalid_toplevel` | 0 | 0 |

The typed recorder skipped the wrong-interface request in `03414` at operation 10. Its later setters and manager destructor were accepted. The model checks the wrong-interface and stale-target cases separately. A toplevel has no tag readback request or event, so coverage of the setters comes from requests followed by confirmed processing fences. It establishes neither persistent placement nor user-visible rendering. [Gap and overlap audit](../gaps/toplevel-tag.md)

## Generated controls

All three headless runs reported `compositor ok` and replayed as consistent. The empty-string and duplicate-tag programs executed every operation and reached the four previously covered clause IDs. The invalid-target control confirmed retirement of the toplevel at roundtrip 8. The recorder then skipped setter 9 with `skip:dead_arg`. The typed model control submits the expired incarnation and matches `wl_display.invalid_object` (`0`) in the combined model. The supplied model error is synthetic and the recorded coverage for `set.invalid_toplevel` remains zero. [Replay](../runs/phase4/toplevel-tag/replay.tsv) · [Invalid-target program](../generated/toplevel-tag/xdg_toplevel_tag_manager_v1.set.invalid_toplevel.wlfz) · [Invalid-target recording](../runs/phase4/toplevel-tag/generated/toplevel-tag/xdg_toplevel_tag_manager_v1.set.invalid_toplevel/repro.log) · [Synthetic model check](../runs/phase4/toplevel-tag/synthetic-retired-target.tsv) · [Display error XML](../../../protocols/wayland/wayland.xml#L91)

| Key | Class | Evidence |
| --- | --- | --- |
| `toplevel-tag/empty-metadata` | Protocol gap | Empty tag operation 11 and empty description operation 13 each completed their own roundtrip at operations 12 and 14. XML permits changes after the initial commit and leaves empty-string behavior open. [Program](../generated/toplevel-tag/gap-empty-metadata.wlfz) · [Recording](../runs/phase4/toplevel-tag/generated/toplevel-tag/gap-empty-metadata/repro.log) · [XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L48) |
| `toplevel-tag/duplicate-policy` | Protocol gap | Two live toplevels accepted the same tag before roundtrip 13. A replacement incarnation accepted it before roundtrip 23. The XML says “How the potentially resulting conflicts are handled is compositor policy.” This exchange shows acceptance and leaves persistence and conflict resolution unobserved. [Program](../generated/toplevel-tag/gap-duplicate-tags.wlfz) · [Recording](../runs/phase4/toplevel-tag/generated/toplevel-tag/gap-duplicate-tags/repro.log) · [XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L55) |
