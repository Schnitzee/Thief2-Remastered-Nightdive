// Buffered playback keeps authored speech clips intact when one schema
// immediately starts the next. Pass only schemas with this authored donor.
function T2BufferSpeechSchema(schema, donor)
{
    local flags = Property.Get(schema, "SchPlayParams", "Flags");
    if (typeof flags == "integer" && (flags & 32) != 0)
    {
        Property.CopyFrom(schema, "SchPlayParams", donor);
        Property.Set(schema, "SchPlayParams", "Flags", flags & ~32);
    }
    return Property.Get(schema, "SchPlayParams", "Flags");
}
