-- lua/config/secrets.lua
-- One rule naming the files whose contents must never leave the machine.
local M = {}

local KEY_NAMES = { id_rsa = true, id_ed25519 = true, id_ecdsa = true }
local SECRET_DIRS = { [".ssh"] = true, [".gnupg"] = true }

---True when `path` names a secret file: env file, ssh/gnupg file, private key.
---@param path string
---@return boolean
function M.is_secret(path)
	local base = path:match("([^/]*)$") or path
	if base == ".env" or base:sub(1, 5) == ".env." then
		return true
	end
	if KEY_NAMES[base] or base:match("%.pem$") or base:match("%.key$") then
		return true
	end
	for part in path:gmatch("[^/]+") do
		if SECRET_DIRS[part] then
			return true
		end
	end
	return false
end

return M
