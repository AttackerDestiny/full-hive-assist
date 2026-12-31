return function(P)
    local facts={ownedGear={},equippedGear={}}
    assert(not P.gearPrerequisite(facts,"TackyPlanter"),"Missing purchase blocks Tacky")
    facts.equippedGear["Bubble Mask"]=true
    assert(not P.gearPrerequisite(facts,"TackyPlanter"),"Equipped alone does not prove purchase")
    facts.ownedGear["Bubble Mask"]=true
    assert(P.gearPrerequisite(facts,"TackyPlanter"),"Purchased and equipped Bubble Mask admits Tacky")
    facts.equippedGear["Bubble Mask"]=false
    assert(not P.gearPrerequisite(facts,"TackyPlanter"),"Changing masks removes Tacky eligibility")
    facts.equippedGear=nil
    assert(not P.gearPrerequisite(facts,"TackyPlanter"),"Unknown equipment fails closed")
    return {passed=5}
end
