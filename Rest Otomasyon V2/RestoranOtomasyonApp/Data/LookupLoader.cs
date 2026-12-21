using System;
using System.Collections.Generic;
using System.Data;

namespace RestoranOtomasyonApp.Data
{
    /// <summary>ComboBox kaynaklarını stored procedure ile yükler.</summary>
    public static class LookupLoader
    {
        public const string DisplayColumn = "__Display";

        public static DataTable Load(string procedureName, string[] displayColumns, bool withAllItem)
        {
            return Load(procedureName, displayColumns, withAllItem, false);
        }

        /// <summary>
        /// Lookup tablosunu yükler. allowEmpty=true ise en üste "(Seçilmedi)" satırı eklenir;
        /// böylece opsiyonel yabancı anahtarlar temizlenebilir.
        /// </summary>
        public static DataTable Load(string procedureName, string[] displayColumns, bool withAllItem, bool allowEmpty)
        {
            DataTable table = Db.Table(procedureName);
            table.Columns.Add(DisplayColumn, typeof(string));

            foreach (DataRow row in table.Rows)
            {
                var parts = new List<string>();
                foreach (string column in displayColumns)
                {
                    parts.Add(Format(row[column]));
                }
                row[DisplayColumn] = string.Join(" - ", parts);
            }

            if (allowEmpty)
            {
                DataRow empty = table.NewRow();
                foreach (DataColumn column in table.Columns)
                {
                    if (column.ColumnName != DisplayColumn && !column.AllowDBNull)
                    {
                        empty[column] = GetDefault(column.DataType);
                    }
                }
                empty[DisplayColumn] = "(Seçilmedi)";
                table.Rows.InsertAt(empty, 0);
            }

            if (withAllItem)
            {
                DataRow all = table.NewRow();
                all[DisplayColumn] = "(Tümü)";
                table.Rows.InsertAt(all, 0);
            }
            return table;
        }

        private static object GetDefault(Type type)
        {
            return type.IsValueType ? Activator.CreateInstance(type) : DBNull.Value;
        }

        private static string Format(object value)
        {
            if (value == null || value == DBNull.Value) return string.Empty;
            if (value is decimal) return ((decimal)value).ToString("N2");
            if (value is DateTime) return ((DateTime)value).ToString("dd.MM.yyyy HH:mm");
            return Convert.ToString(value);
        }
    }
}
