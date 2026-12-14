-- Normal Play and published servers skip the integration driver.
if game:GetService("RunService"):IsStudio() then
    local test=game:GetService("StudioTestService")
    if test:GetTestArgs()=="NOVA/party" or test:GetTestArgs()=="NOVA/session" or test:GetTestArgs()=="NOVA/acceptance" or test:GetTestArgs()=="NOVA/batch1" or test:GetTestArgs()=="NOVA/batch-stress" or test:GetTestArgs()=="NOVA/stats" or test:GetTestArgs()=="NOVA/side-duels" or test:GetTestArgs()=="NOVA/side-duel-invite" then
        require(game.ServerStorage.NOVATesting.Session)()
    end
end
