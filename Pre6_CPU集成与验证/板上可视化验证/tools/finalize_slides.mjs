import path from 'node:path';
import fs from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const runtime='C:/Users/Donson/.cache/codex-runtimes/codex-primary-runtime/dependencies';
process.env.RUNTIME_NODE_MODULES=runtime+'/node/node_modules';
const skill='C:/Users/Donson/.codex/plugins/cache/openai-primary-runtime/presentations/26.1103.10131/skills/presentations';
const {finalizePresentation}=await import(pathToFileURL(skill+'/container_tools/artifact_tool_utils.mjs').href);
const work=path.resolve(process.argv[2]);
await fs.mkdir(path.join(work,'final'),{recursive:true});
const owners=[5,9,10,11,12,13,14,15,17,18,20,21];
// Retained candidate labels were repaired to point at their existing workbook
// header cells by repair_chart_links.py. Neither caches nor workbooks changed.
const result=await finalizePresentation({workspaceDir:work,candidatePath:path.join(work,'merged_formula_fixed.pptx'),finalPath:path.join(work,'final/Pre6_Group2_板上验证更新版.pptx'),pythonExecutable:runtime+'/python/python.exe',integrityValidatorPath:skill+'/container_tools/inspect_presentation_package_integrity.py',layoutValidatorPath:skill+'/container_tools/inspect_presentation_layout_geometry.py',layoutArgs:['--expected-slide-size-emu','12192000,6858000',...owners.flatMap(n=>['--require-native-table-slide',String(n)])],explicitTotalSlideCount:27,requiredNativeTableOwnerSlides:owners,requiredNativeChartOwnerSlides:[16,22],verifyArtifactToolImport:true,receiptPath:path.join(work,'merged_validation.json')});
console.log(JSON.stringify({status:'PRE6_MERGED_VALIDATED',result}));
