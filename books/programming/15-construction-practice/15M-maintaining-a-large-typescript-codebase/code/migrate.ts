import ts = require("typescript");
import { Linter, Rule } from "eslint";
import parser = require("@typescript-eslint/parser");
import * as fs from "node:fs";
import * as path from "node:path";
import { execFileSync } from "node:child_process";
import assert = require("node:assert/strict");

const oldName = "legacyQuote";
const newName = "quoteFor";
const rule = require("../review-rule.cjs") as Rule.RuleModule;
const files = ["api.ts", "direct.ts", "alias.ts", "namespace.ts", "main.ts"];

function project(root: string, output?: string) {
    return ts.createProgram(files.map(file => path.join(root,file)), {
        strict:true,
        target:ts.ScriptTarget.ES2022,
        module:ts.ModuleKind.CommonJS,
        moduleResolution:ts.ModuleResolutionKind.Node10,
        types:["node"],
        typeRoots:[path.join(__dirname,"../node_modules/@types")],
        ...(output ? {outDir:output} : {noEmit:true}),
    });
}

type Edit = {start:number; end:number; file:string; line:number; old:string; replacement:string};

function transform(root: string, output: string): Edit[] {
    const program = project(root);
    const errors = ts.getPreEmitDiagnostics(program);
    assert.equal(errors.length,0);
    const checker = program.getTypeChecker();
    const api = program.getSourceFile(path.join(root,"api.ts"))!;
    const declaration = api.statements.find((node): node is ts.FunctionDeclaration =>
        ts.isFunctionDeclaration(node) && node.name?.text === oldName);
    assert(declaration?.name);
    const target = checker.getSymbolAtLocation(declaration.name);
    assert(target);
    function resolves(node: ts.Node): boolean {
        let found = checker.getSymbolAtLocation(node);
        if (found && (found.flags & ts.SymbolFlags.Alias)) found = checker.getAliasedSymbol(found);
        return found === target;
    }
    const changes: Edit[] = [];
    fs.mkdirSync(output,{recursive:true});
    for (const file of files) {
        const source = program.getSourceFile(path.join(root,file))!;
        const edits: Edit[] = [];
        function visit(node: ts.Node) {
            if (ts.isIdentifier(node) && node.text === oldName) {
                const owner = node.parent;
                let allowed = resolves(node);
                if (ts.isImportSpecifier(owner)) {
                    // Only rename the imported name in an explicitly aliased binding.
                    allowed = (owner.propertyName ? owner.propertyName === node : owner.name === node)
                        && resolves(owner.name);
                }
                if (allowed) {
                    assert(!ts.isShorthandPropertyAssignment(owner), "shorthand is outside this rewrite contract");
                    const start = node.getStart(source);
                    edits.push({start,end:node.getEnd(),file,line:source.getLineAndCharacterOfPosition(start).line+1,
                                old:oldName,replacement:newName});
                }
            }
            ts.forEachChild(node,visit);
        }
        visit(source);
        let body = source.getFullText();
        for (const edit of [...edits].sort((a,b)=>b.start-a.start)) {
            assert.equal(body.slice(edit.start,edit.end), oldName);
            body = body.slice(0,edit.start)+newName+body.slice(edit.end);
        }
        fs.writeFileSync(path.join(output,file),body);
        changes.push(...edits);
    }
    return changes;
}

function compileAndRun(root: string, output: string): unknown {
    const p = project(root,output);
    const issues = ts.getPreEmitDiagnostics(p);
    assert.equal(issues.length,0,JSON.stringify(issues.map(x=>ts.flattenDiagnosticMessageText(x.messageText,"\n"))));
    assert.equal(p.emit().emitSkipped,false);
    return JSON.parse(execFileSync(process.execPath,[path.join(output,"main.js")],{encoding:"utf8"}));
}

function review(root: string) {
    const linter = new Linter();
    return files.flatMap(file => {
        const reports = linter.verify(fs.readFileSync(path.join(root,file),"utf8"),[{
            files:["**/*.ts"],
            languageOptions:{ parser, ecmaVersion:2022, sourceType:"module" },
            plugins:{ migration:{rules:{ review:rule }} },
            rules:{"migration/review":"warn"},
        }],{filename:file});
        assert(!reports.some(x=>x.fatal || x.ruleId !== "migration/review"),JSON.stringify(reports));
        return reports.map(x=>({file,line:x.line,column:x.column,message:x.message}));
    });
}

function run() {
    const root = process.argv[2], work = process.argv[3];
    const baseline = path.join(root,"data","legacy");
    const automatic = path.join(work,"automatic"), reviewed = path.join(work,"reviewed");
    const evidence = path.join(root,"evidence");
    const expected = JSON.parse(fs.readFileSync(path.join(root,"data","expected.json"),"utf8"));
    assert.deepEqual(compileAndRun(baseline,path.join(work,"before")),expected);

    const changes = transform(baseline,automatic);
    assert.equal(changes.length,5,JSON.stringify(changes));
    assert.equal(new Set(changes.map(x=>x.file)).size,4);
    const findings = review(automatic);
    assert.equal(findings.length,2,JSON.stringify(findings));
    assert(findings.every(x=>x.file==="namespace.ts"));
    const stopIssues = ts.getPreEmitDiagnostics(project(automatic)).map(d=>({
        code:d.code,file:d.file && path.basename(d.file.fileName),
        message:ts.flattenDiagnosticMessageText(d.messageText,"\n"),
    }));
    assert.equal(stopIssues.length,2,JSON.stringify(stopIssues));
    assert(stopIssues.every(x=>x.code===7053 && x.file==="namespace.ts"));

    fs.cpSync(automatic,reviewed,{recursive:true});
    const instructions: {file:string,before:string,after:string}[] =
        JSON.parse(fs.readFileSync(path.join(root,"data","review.json"),"utf8"));
    assert.equal(instructions.length,findings.length);
    for (const step of instructions) {
        assert.equal(step.file,"namespace.ts");
        const file = path.join(reviewed,step.file);
        const body = fs.readFileSync(file,"utf8");
        assert.equal(body.split(step.before).length,2);
        fs.writeFileSync(file,body.replace(step.before,step.after));
    }
    assert.deepEqual(compileAndRun(reviewed,path.join(work,"after")),expected);
    assert(fs.readFileSync(path.join(reviewed,"direct.ts"),"utf8").includes("unrelated(legacyQuote: number)"));
    assert(fs.readFileSync(path.join(reviewed,"namespace.ts"),"utf8").includes('return pricing["legacyQuote"];'));

    fs.mkdirSync(evidence,{recursive:true});
    fs.cpSync(automatic,path.join(evidence,"automatic"),{recursive:true});
    fs.cpSync(reviewed,path.join(evidence,"reviewed"),{recursive:true});
    fs.writeFileSync(path.join(evidence,"report.json"),JSON.stringify({
        automatic:changes, review:findings, intermediateCompilerDiagnostics:stopIssues, compiledExpected:expected,
    },null,2)+"\n");
    console.log("5 symbol-aware identifier edits in 4 files; 2 computed accesses sent to review");
    console.log("Original and reviewed projects compiled and produced the same 8 observations");
}
run();
