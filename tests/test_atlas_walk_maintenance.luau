return function(install)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function fixture(kind)
        local e={};local stopped=kind=="paused";local hooks=0;local report
        local original=function()end;local target=function()end
        local h={Health=100,MoveTo=function()end}
        local b={Target=target,cfg={vars={cannon=false,jumpshortcuts=false}},find=function()end,
            handlers={},jump=function()end,root=function()return {Position=Vector3.zero}end,
            humanoid=function()return h end,landing=function()end,state={},closed=function()return{}end,
            gate=function()end,Anchor={Parent=true},nodes={},links={}}
        local H={env=e,owner=1,job="job",time=function()return 1 end,clock=function()return 0 end,wait=function()end,
            gravity=function()return 192 end,navigation=function()end,character=function()end,
            ready=function()if kind=="pending"then error("pending",0)end end,binding=function()return b end,
            alive=function()return true end,paused=function()return stopped end,pause=function(v)stopped=v end,
            report=function(v)report=v end,hook=function(t,f)
                hooks+=1;assert(t==target)
                if kind=="hook-error"then error("hook unavailable",0)end
                return original
            end}
        local P=function()return function()end end
        local F=function(host)return function(to,label)
            if kind=="blocked"then error("No route",0)end
            local r=host.report(to,label);r.Arrived=true;r.State="arrived"
        end end
        local N=function()return function()end end
        return H,P,F,N,e,function()return stopped,hooks,report end
    end
    local H,P,F,N,e,state=fixture("success")
    local r=install(H,P,F,N)
    local stopped,hooks=state()
    check(r.State=="installed"and hooks==1 and not stopped,"One native hook installs under a restored Atlas pause")
    check(r.Original and r.Target and r.FeatherBinding.cfg==r.Config,"Original metadata and explicit Feather binding are retained")
    check(install(H,P,F,N)==r and select(2,state())==1,"Re-execution cannot stack native wrappers")
    r.Revision=4
    check(install(H,P,F,N)==r and r.Revision==5 and select(2,state())==1,"Older owned maintenance migrates without a second hook")
    check(r.Implementation(Vector3.new(10,0,0),"Sunflower")and r.Arrivals==1 and r.LastArrival.State=="arrived","Only actual completed walking records arrival")
    H.owner=2;check(not pcall(install,H,P,F,N),"Another account cannot adopt native ownership")
    H,P,F,N,e,state=fixture("paused");r=install(H,P,F,N);check(state()==true,"An intentional Atlas stop stays enabled")
    H,P,F,N,e,state=fixture("pending");check(not pcall(install,H,P,F,N)and select(2,state())==0,"Pending work blocks before hook/pause")
    H,P,F,N,e,state=fixture("hook-error");check(not pcall(install,H,P,F,N)and not state()and e.AtlasNativeWalkPatch.State=="failed","Hook failure restores native pause")
    H,P,F,N,e,state=fixture("blocked");r=install(H,P,F,N);local goal=Vector3.new(1,0,0)
    check(not pcall(r.Implementation,goal,"No route")and r.Arrivals==0,"A failed route never fabricates arrival")
    check(not pcall(r.Implementation,goal,"No route")and r.Report.State=="waiting-route","Same-origin failure backs off")
    return {passed=passed}
end
