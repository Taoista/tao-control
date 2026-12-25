// JavaScript for Automation. Only YouTube watch/shorts tabs receive player queries.
function run(args) {
    const mode = args[0], target = args[1], action = args[2];
    const known = {
        play: "v.play().catch(()=>{});",
        pause: "v.pause();",
        back: "v.currentTime=Math.max(0,v.currentTime-10);",
        forward: "v.currentTime=Math.min(v.duration||Infinity,v.currentTime+10);"
    };
    let tabs = [], issues = [];
    for (const name of ["Google Chrome","Safari"]) {
        const app = Application(name);
        if (!app.running()) continue;
        try {
            for (const win of app.windows()) {
                for (const tab of win.tabs()) {
                    const url = tab.url() || "";
                    if (!/^https:\/\/(?:www\.|m\.)?youtube\.com\/(?:watch\?|shorts\/)/.test(url)) continue;
                    const key = JSON.stringify([name, win.id(), name === "Safari" ? tab.index() : tab.id(), url]);
                    if (mode === "command" && target !== key) continue;
                    const command = mode === "command" ? known[action] : "";
                    if (mode === "command" && !command) continue;
                    const script = "(()=>{if(!['youtube.com','www.youtube.com','m.youtube.com'].includes(location.hostname))return '';const v=document.querySelector('video.html5-main-video')||document.querySelector('video');if(!v)return '';"+command+"return JSON.stringify({title:document.title.replace(/ - YouTube$/,''),playing:!v.paused&&!v.ended,position:v.currentTime||0,duration:Number.isFinite(v.duration)?v.duration:0,visible:!document.hidden})})()";
                    try {
                        const raw = name === "Safari" ? app.doJavaScript(script,{in:tab}) : tab.execute({javascript:script});
                        if (raw) {
                            tabs.push(Object.assign({key,browser:name,controllable:true},JSON.parse(raw)));
                            if (mode === "command") return JSON.stringify({tabs,issues});
                        }
                    } catch(e) {
                        issues.push(name + " · permite JavaScript desde eventos de Apple");
                        if (mode === "scan") tabs.push({key,browser:name,title:name==="Safari"?tab.name():tab.title(),playing:false,visible:false,position:0,duration:0,controllable:false});
                    }
                }
            }
        } catch(e) { issues.push(name + " · revisa el permiso de Automatización"); }
    }
    return JSON.stringify({tabs,issues});
}
