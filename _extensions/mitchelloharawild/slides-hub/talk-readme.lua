-- talk-readme shortcode: the top of a talk repo's README, from the deck's
-- front matter, so the README and the hub listing say the same things.
--
--   {{< talk-readme >}}                 reads index.qmd (else index.Rmd)
--   {{< talk-readme file=talk.qmd >}}   another document
--
-- Writes, from what the front matter has:
--   # <pagetitle>
--   <Kind> at <event> in <place> (<date>).
--   Slides: <hub URL from hub.slug, else citation.url>
--   Recording: <hub.video>, and the `image` (the title slide)
--   linking to it (to the slides without a recording)
--   #### Abstract
--   <description>


local MONTHS = {
  "January", "February", "March", "April", "May", "June", "July",
  "August", "September", "October", "November", "December",
}

local function str(x)
  if x == nil then return nil end
  local s = type(x) == "string" and x or pandoc.utils.stringify(x)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return nil end
  return s
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local function dirname(path)
  return path:match("^(.*)[/\\][^/\\]*$") or "."
end

-- The front matter of a document, as pandoc metadata.
local function front_matter(path)
  local text = read_file(path)
  if not text then return nil end
  text = text:gsub("\r\n", "\n")
  local yaml = text:match("^%-%-%-\n(.-\n)%-%-%-%s*\n") or text:match("^%-%-%-\n(.-\n)%-%-%-%s*$")
  if not yaml then return {} end
  return pandoc.read("---\n" .. yaml .. "---\n", "markdown").meta
end

local function long_date(d)
  d = str(d)
  if not d then return nil end
  local y, m, day = d:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)")
  if not y then return d end
  return string.format("%d %s %s", tonumber(day), MONTHS[tonumber(m)], y)
end

local function blocks_of(x)
  if x == nil then return nil end
  if pandoc.utils.type(x) == "Blocks" then return x end
  if pandoc.utils.type(x) == "Inlines" then return pandoc.Blocks { pandoc.Para(x) } end
  local s = str(x)
  return s and pandoc.read(s, "markdown").blocks or nil
end

local function link(url, text)
  return pandoc.Link(text or url, url)
end

return {
  ["talk-readme"] = function(args, kwargs)
    local dir = dirname(quarto.doc.input_file or ".")
    local file = str(kwargs["file"])
    local candidates = file and { file } or { "index.qmd", "index.Rmd" }
    local meta, used
    for _, f in ipairs(candidates) do
      meta = front_matter(dir .. "/" .. f)
      if meta then used = f break end
    end
    if not meta then
      quarto.log.warning("[talk-readme] none of " .. table.concat(candidates, ", ") .. " found")
      return pandoc.Blocks {}
    end

    local citation = type(meta.citation) == "table" and meta.citation or {}
    local hub = type(meta.hub) == "table" and meta.hub or {}
    local title = str(citation.title) or str(meta.pagetitle) or str(meta.title) or used
    local event, place = str(citation["event-title"]), str(citation["event-place"])
    local date = long_date(meta.date)
    local kind = str(citation.genre) or "Talk"
    local slug = str(hub.slug)
    -- the hub's address: hub.url, else https://<owner>.github.io/<name>/ from hub.repo
    local site = str(hub.url)
    local repo = str(hub.repo)
    if not site and repo and repo:match("^[%w_.-]+/[%w_.-]+$") then
      local owner, name = repo:match("^([^/]+)/(.+)$")
      if name:lower() == owner:lower() .. ".github.io" then
        site = "https://" .. name:lower() .. "/"
      else
        site = "https://" .. owner:lower() .. ".github.io/" .. name .. "/"
      end
    end
    if site and not site:match("/$") then site = site .. "/" end
    local slides = (slug and site and (site .. slug .. "/")) or str(citation.url)
    local video = str(hub.video)
    local image = str(meta.image)

    local out = pandoc.Blocks {}
    out:insert(pandoc.Header(1, title))
    local subtitle = str(meta.subtitle)
    if subtitle then out:insert(pandoc.Para { pandoc.Emph(subtitle) }) end

    -- "Contributed talk at useR! 2026 in Warsaw, Poland (9 July 2026)."
    local line = kind:sub(1, 1):upper() .. kind:sub(2)
    if event then line = line .. " at " .. event end
    if place then line = line .. " in " .. place end
    if date then line = line .. " (" .. date .. ")" end
    out:insert(pandoc.Para(line .. "."))

    local items = {}
    if slides then
      table.insert(items, { pandoc.Plain { pandoc.Strong "Slides:", pandoc.Space(), link(slides) } })
    end
    if video then
      table.insert(items, { pandoc.Plain { pandoc.Strong "Recording:", pandoc.Space(), link(video) } })
    end
    if #items > 0 then out:insert(pandoc.BulletList(items)) end

    local target = video or slides
    if image then
      local img = pandoc.Image({}, image)
      out:insert(pandoc.Para { target and pandoc.Link({ img }, target) or img })
    end

    local abstract = blocks_of(meta.description) or blocks_of(meta.abstract)
    if abstract then
      out:insert(pandoc.Header(4, "Abstract"))
      out:extend(abstract)
    end
    return out
  end,
}
