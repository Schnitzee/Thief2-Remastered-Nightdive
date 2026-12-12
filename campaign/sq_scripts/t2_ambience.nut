// Buffer original environmental music that the remaster's streaming mixer truncates.
// Native markers, schema gains, loop delays and sample choices still drive playback.
class T2BufferedAmbience extends SqRootScript
{
    function OnBeginScript()
    {
        foreach (name in ["m02orchestra", "m04tones", "m07mainL", "m09vlncalm1",
                          "m09gregorian", "m10sad", "m11gregorian", "m13gregorian"])
        {
            local schema = Object.Named(name);
            if (!schema)
                continue;

            local flags = Property.Get(schema, "SchPlayParams", "Flags");
            if (typeof flags == "integer" && (flags & 32) != 0)
                Property.Set(schema, "SchPlayParams", "Flags", flags & ~32);
        }
    }
}
