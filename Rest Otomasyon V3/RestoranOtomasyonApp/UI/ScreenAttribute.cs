using System;

namespace RestoranOtomasyonApp.UI
{
    /// <summary>
    /// Bir formu ana ekranda otomatik buton/kart olarak listeler.
    /// MainForm, çalışma anında bu özniteliği taşıyan formları bulur; yeni ekran eklemek
    /// ana formda değişiklik gerektirmez.
    /// </summary>
    [AttributeUsage(AttributeTargets.Class, AllowMultiple = false)]
    public sealed class ScreenAttribute : Attribute
    {
        public string Group { get; private set; }
        public string Title { get; private set; }
        public string Description { get; private set; }
        public string Glyph { get; private set; }
        public int Order { get; private set; }
        public string Badge { get; private set; }

        public ScreenAttribute(string group, string title, string description, string glyph, int order)
            : this(group, title, description, glyph, order, null)
        {
        }

        public ScreenAttribute(string group, string title, string description, string glyph, int order, string badge)
        {
            Group = group;
            Title = title;
            Description = description;
            Glyph = glyph;
            Order = order;
            Badge = badge;
        }
    }
}
