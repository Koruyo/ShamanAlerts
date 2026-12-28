-- Single edits must not release unrelated native frames or reset ongoing events.
local ns=dofile("tests/setup.lua")
local S=ns.Studio
local created,released=0,0
ns.Proc.backup=function(a)
 created=created+1
 return {name=a.name,live=true}
end
ns.Proc.backupVisible=function(b) assert(b.live,"released backup reused") end
ns.procRelease=function(b)
 assert(b.live,"double release")
 b.live=false
 released=released+1
end
local function new(name)
 local a=S.New(name,123)
 a.enabled=true
 a.rules={S.Trigger("event",123)}
 a.rules[1].op,a.rules[1].value=">",0
 return a
end
assert(S.Commit(1,new("First")))
assert(S.Commit(2,new("Second")))
local second=S.state[2]
local saved=S.Data()[2]
assert(created==2 and released==0)
S.driver.scripts.OnEvent(S.driver,"UNIT_SPELLCAST_SUCCEEDED","player",nil,123)
S.Tick()
assert(second.shown)
assert(S.Toggle(1))
assert(S.state[2]==second and second.backup.live and released==1)
S.Tick()
assert(second.shown and second.previously)
assert(S.Commit(1,nil))
assert(S.Data()[1]==saved)
assert(S.state[1]==second and second.backup.live)
S.Tick()
assert(second.shown and created==2)
assert(S.Commit(2,new("Another")))
assert(second.backup.live and created==3)
S.Restart()
assert(not second.backup.live and released==3)
S.Tick()
assert(not S.state[1].shown)
assert(S.Commit(1,nil) and S.Commit(1,nil))
assert(released==created)
io.write("Advanced alert lifecycle OK\n")
