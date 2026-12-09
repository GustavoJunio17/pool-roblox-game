--!strict
-- Atalho para o jogo: GameRules já ligado à config real. (Os testes montam o seu próprio.)

local Game = require(script.Parent.Parent.Config.Game)
local GameRules = require(script.Parent.GameRules)
local PoolRules = require(script.Parent.PoolRules)
local PetRules = require(script.Parent.PetRules)
local MetaRules = require(script.Parent.MetaRules)
local StatueRules = require(script.Parent.StatueRules)
local Mutations = require(script.Parent.Mutations)
local SocialRules = require(script.Parent.SocialRules)
local ZoneMechanics = require(script.Parent.ZoneMechanics)
local TradeRules = require(script.Parent.TradeRules)
local IndexRules = require(script.Parent.IndexRules)

return GameRules.new(Game, PoolRules, PetRules, MetaRules, StatueRules, Mutations, SocialRules, ZoneMechanics, TradeRules, IndexRules)
