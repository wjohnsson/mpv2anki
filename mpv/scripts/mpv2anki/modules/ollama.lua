-----------------------------------------------------------------------
-- scripts/mpv2anki/modules/ollama.lua
-----------------------------------------------------------------------
--[[
    Ollama integration for automatic translation of subtitles.
    Uses local Ollama installation to translate text to target language.
]]--
-----------------------------------------------------------------------

local mp = require('mp')
local utils = require('mp.utils')
local msg = require('mp.msg')
local config = require('config')

local ollama = {}

--- Translate text using Ollama
-- @param text The text to translate
-- @return Translated text or nil if translation fails
function ollama.translate(text)
    if not config.OLLAMA or config.OLLAMA.ENABLED ~= 'true' then
        return nil
    end

    if not text or text == "" then
        return nil
    end

    local target_language = config.OLLAMA.TARGET_LANGUAGE or 'English'

    local prompt = string.format(
        "Translate the following text to %s. Return only the translation, no explanations or additional text:\n\n%s",
        target_language,
        text
    )

    local request = {
        prompt = prompt,
        stream = false
    }

    -- Only add model if specified (let Ollama use default otherwise)
    if config.OLLAMA.MODEL and config.OLLAMA.MODEL ~= '' then
        request.model = config.OLLAMA.MODEL
    end

    local json_request = utils.format_json(request)
    local api_url = (config.OLLAMA.URL or 'http://localhost:11434') .. "/api/generate"

    local curl_args = {
        "curl",
        api_url,
        "-X", "POST",
        "-H", "Content-Type: application/json",
        "-d", json_request,
        "--max-time", tostring(config.OLLAMA.TIMEOUT or 30),
        "--silent"
    }

    msg.info("Sending translation request to Ollama: " .. text)

    local result = mp.command_native({
        name = "subprocess",
        args = curl_args,
        capture_stdout = true,
        capture_stderr = true
    })

    if result.status ~= 0 then
        msg.error("Ollama request failed: " .. (result.stderr or "unknown error"))
        return nil
    end

    -- Parse JSON response
    local response = utils.parse_json(result.stdout)
    if response and response.response then
        -- Trim whitespace from response
        local translation = response.response:match("^%s*(.-)%s*$")
        msg.info("Translation received: " .. translation)
        return translation
    end

    msg.error("Failed to parse Ollama response: " .. (result.stdout or "empty response"))
    return nil
end

return ollama
