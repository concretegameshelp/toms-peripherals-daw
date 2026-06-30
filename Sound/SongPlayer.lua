local soundPlayer = {}

soundPlayer.playing = false
soundPlayer.firstCycle = false
soundPlayer.playLine = false
soundPlayer.playingOption = 1 -- 1 pattern, 2 song
soundPlayer.patternData = nil
soundPlayer.songData = nil

soundPlayer.patternPlayHeadPosition = 1
soundPlayer.songPlayHeadPosition = 1
soundPlayer.songTickPosition = 1

soundPlayer.songOptions = _G.globalCurrentSong and _G.globalCurrentSong.songOptions or {
    songOptions = {
        songName = "Song Name",
        bpm = 90,
        patternLength = 4,
        songLength = 12
    },
    patterns = {},
    patternsOptions = {},
    song = {}
}
soundPlayer.patternOptions = _G.globalCurrentSong.patternsOptions

function soundPlayer.init(speakerLeft, speakerRight, sharedTable)
    while true do
        if soundPlayer.playing then
            if soundPlayer.playingOption == 1 then
                local maxPlayHeadPosition = math.max(4, _G.globalCurrentSong.songOptions.patternLength * 4)

                if soundPlayer.playLine or soundPlayer.firstCycle then
                    if soundPlayer.patternPlayHeadPosition > maxPlayHeadPosition then
                        soundPlayer.patternPlayHeadPosition = 1

                        if not soundPlayer.firstCycle then
                            soundPlayer.firstCycle = false
                            soundPlayer.playing = false
                            soundPlayer.playLine = false
                            goto continue
                        end
                    end

                    local column

                    if not soundPlayer.patternData then
                        soundPlayer.patternData = _G.globalCurrentSong.patterns[sharedTable.patternSelected or 1] or nil
                    end

                    if soundPlayer.patternData then
                        local currentBar = math.floor((soundPlayer.patternPlayHeadPosition - 1) / 4) + 1
                        local currentStep = ((soundPlayer.patternPlayHeadPosition - 1) % 4) + 1
                        
                        local bar = soundPlayer.patternData[currentBar] 
                        if bar and bar[currentStep] then
                            column = bar[currentStep]
                        end
                    end
                    
                    if column then
                        local patternOptions = _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected or 1]
                        local instrument = patternOptions and patternOptions.instrument or "harp"
                        local volumeLeft = patternOptions and patternOptions.volumeLeft or 1
                        local volumeRight = patternOptions and patternOptions.volumeRight or 1

                        for y = 1, 25 do
                            if column[y] then
                                speakerLeft.playNote(instrument, volumeLeft, 24-(y-1))
                                speakerRight.playNote(instrument, volumeRight, 24-(y-1))
                            end
                        end
                    end

                    soundPlayer.firstCycle = false
                    soundPlayer.playLine = false
                end
                
                soundPlayer.patternPlayHeadPosition = soundPlayer.patternPlayHeadPosition + 1
                if soundPlayer.patternPlayHeadPosition > maxPlayHeadPosition then soundPlayer.patternPlayHeadPosition = 1 end
                os.sleep((60 / (_G.globalCurrentSong.songOptions.bpm or 90)) / 4)
                soundPlayer.playLine = true

            elseif soundPlayer.playingOption == 2 then
                local patternTicks = (_G.globalCurrentSong.songOptions.patternLength or 4) * 4
                local patternTicks = (_G.globalCurrentSong.songOptions.patternLength or 4) * 4
                local maxTicks = math.max(4, (_G.globalCurrentSong.songOptions.songLength or 12) * patternTicks)

                if soundPlayer.playLine or soundPlayer.firstCycle then
                    if soundPlayer.songTickPosition > maxTicks then
                        soundPlayer.songTickPosition = 1
                        soundPlayer.songPlayHeadPosition = 1

                        if not soundPlayer.firstCycle then
                            soundPlayer.firstCycle = false
                            soundPlayer.playing = false
                            soundPlayer.playLine = false
                            goto continue
                        end
                    end

                    local S = soundPlayer.songTickPosition
                    local currentSongColumn = math.floor((S - 1) / patternTicks) + 1
                    local tickWithinPattern = ((S - 1) % patternTicks) + 1

                    soundPlayer.songPlayHeadPosition = currentSongColumn

                    local pBar = math.floor((tickWithinPattern - 1) / 4) + 1
                    local pStep = ((tickWithinPattern - 1) % 4) + 1

                    if _G.globalCurrentSong.song and _G.globalCurrentSong.song[currentSongColumn] then
                        for y = 1, 8 do
                            local patternIndex = _G.globalCurrentSong.song[currentSongColumn][y]
                            if patternIndex then
                                local patternData = _G.globalCurrentSong.patterns[patternIndex]
                                
                                if patternData and patternData[pBar] and patternData[pBar][pStep] then
                                    local column = patternData[pBar][pStep]
                                    local patternOptions = _G.globalCurrentSong.patternsOptions[patternIndex]
                                    local instrument = patternOptions and patternOptions.instrument or "harp"
                                    local volumeLeft = patternOptions and patternOptions.volumeLeft or 1
                                    local volumeRight = patternOptions and patternOptions.volumeRight or 1

                                    for row = 1, 25 do
                                        if column[row] then
                                            speakerLeft.playNote(instrument, volumeLeft, 24-(row-1))
                                            speakerRight.playNote(instrument, volumeRight, 24-(row-1))
                                        end
                                    end
                                end
                            end
                        end
                    end

                    soundPlayer.firstCycle = false
                    soundPlayer.playLine = false
                end

                soundPlayer.songTickPosition = soundPlayer.songTickPosition + 1
                os.sleep((60 / (_G.globalCurrentSong.songOptions.bpm or 90)) / 4)
                soundPlayer.playLine = true
            end
        end
        
        if not soundPlayer.playing then
            os.sleep(0.05)
        end

        ::continue::
    end
end

return soundPlayer