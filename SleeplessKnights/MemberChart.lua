local _, ns = ...

-- Stable colors keep a profession recognizable as the roster and filters change.
local colors = {
    [129]={0.91,0.55,0.59}, [164]={0.55,0.68,0.81}, [165]={0.79,0.48,0.28},
    [171]={0.65,0.50,0.84}, [182]={0.41,0.72,0.40}, [185]={0.94,0.69,0.30},
    [186]={0.63,0.62,0.58}, [197]={0.51,0.60,0.91}, [202]={0.94,0.47,0.32},
    [333]={0.86,0.47,0.74}, [356]={0.33,0.72,0.84}, [393]={0.73,0.71,0.39},
}

-- Directory() emits one row per character and profession, or one unreported row.
local function summarize(rows)
    local byProfession, ranked, seen = {}, {}, {}
    local entries, members, online, unreported = 0, 0, 0, 0
    for _, row in ipairs(rows) do
        local p = row.member
        if not seen[p.guid] then
            seen[p.guid] = true
            members = members + 1
            if p.online then online = online + 1 end
            if not p.prof then unreported = unreported + 1 end
        end
        if p.prof then
            local group = byProfession[p.prof]
            if not group then
                group = {id=p.prof, name=ns.professions[p.prof], count=0, online=0}
                byProfession[p.prof] = group
                ranked[#ranked+1] = group
            end
            group.count = group.count + 1
            if p.online then group.online = group.online + 1 end
            entries = entries + 1
        end
    end
    table.sort(ranked, function(a, b)
        if a.count == b.count then return a.name < b.name end
        return a.count > b.count
    end)
    return ranked, entries, members, online, unreported
end

function ns.CreateMemberChart(parent, label)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", 10, -84)
    panel:SetSize(724, 347)
    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.06, 0.045, 0.029, 0.96)
    local border = panel:CreateTexture(nil, "BORDER")
    border:SetAllPoints()
    border:SetAtlas("common-insideframe")
    label(panel, "GameFontNormalLarge", 20, -14):SetText("Profession popularity")
    local footer = label(panel, "GameFontHighlightSmall", 20, -302)
    footer:SetWidth(280)
    local empty = label(panel, "GameFontDisable", 32, -147)
    local legendX = 321
    for _, heading in ipairs({{"Profession",legendX},{"Members",493},{"Online",565},{"Share",635}}) do
        label(panel, "GameFontNormalSmall", heading[2], -19):SetText(heading[1])
    end

    local slots, triangles = {}, {}
    local radius, turn = 101, 2 * math.pi
    local function triangle(i, startAngle, endAngle, color)
        local tex = triangles[i]
        if not tex then
            tex = panel:CreateTexture(nil, "ARTWORK")
            tex:SetSize(2, 2)
            tex:SetPoint("CENTER", panel, "TOPLEFT", 149, -165)
            triangles[i] = tex
        end
        -- A two-unit quad centered at the pie origin. Collapse the bottom edge
        -- to the center and place its two top corners on the circumference.
        tex:SetVertexOffset(UPPER_LEFT_VERTEX, radius*math.sin(startAngle)+1, radius*math.cos(startAngle)-1)
        tex:SetVertexOffset(UPPER_RIGHT_VERTEX, radius*math.sin(endAngle)-1, radius*math.cos(endAngle)-1)
        tex:SetVertexOffset(LOWER_LEFT_VERTEX, 1, 1)
        tex:SetVertexOffset(LOWER_RIGHT_VERTEX, -1, 1)
        tex:SetColorTexture(unpack(color))
        tex:Show()
    end
    function panel:Update(rows)
        local ranked, entries, members, online, unreported = summarize(rows)
        local used, cumulative = 0, 0
        for i, group in ipairs(ranked) do
            local color = colors[group.id]
            local slot = slots[i]
            if not slot then
                local y = -44 - (i-1)*22
                local swatch = self:CreateTexture(nil, "ARTWORK")
                swatch:SetPoint("TOPLEFT", legendX, y-2)
                swatch:SetSize(10, 10)
                slot = {swatch, label(self,"GameFontHighlight",legendX+17,y),
                    label(self,"GameFontHighlight",493,y), label(self,"GameFontHighlight",565,y),
                    label(self,"GameFontHighlight",635,y)}
                slots[i] = slot
            end
            for _, region in ipairs(slot) do region:Show() end
            slot[1]:SetColorTexture(unpack(color))
            slot[2]:SetText(group.name)
            slot[3]:SetText(tostring(group.count))
            slot[4]:SetText(tostring(group.online))
            slot[5]:SetText(("%.1f%%"):format(100*group.count/entries))

            local startAngle = turn*cumulative/entries
            cumulative = cumulative + group.count
            local endAngle = turn*cumulative/entries
            local pieces = math.ceil(96*group.count/entries)
            local step = (endAngle-startAngle)/pieces
            for j=1,pieces do
                used = used+1
                triangle(used, startAngle+(j-1)*step, startAngle+j*step, color)
            end
        end
        for i=used+1,#triangles do triangles[i]:Hide() end
        for i=#ranked+1,#slots do
            for _, region in ipairs(slots[i]) do region:Hide() end
        end
        empty:SetShown(entries==0)
        empty:SetText(members==0 and "No matching guild members" or "No reported professions")
        footer:SetText(entries>0 and ("Share of %d reported profession %s.\nEach member counts once per profession."):format(entries, entries==1 and "entry" or "entries") or "")
        return members, online, unreported
    end
    return panel
end
