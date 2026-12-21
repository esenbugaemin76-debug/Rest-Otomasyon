using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace RestoranOtomasyonApp.Data
{
    /// <summary>
    /// Uygulamanın tek veri erişim noktası.
    /// Tüm CRUD işlemleri CommandType.StoredProcedure ile çalışır; formlarda ham SQL yoktur.
    /// </summary>
    public static class Db
    {
        private const string DefaultConnection =
            @"Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=RestoranOtomasyon;Integrated Security=True;Connect Timeout=15;MultipleActiveResultSets=True";

        public static string ConnectionString
        {
            get
            {
                ConnectionStringSettings settings = ConfigurationManager.ConnectionStrings["RestoranDb"];
                return settings == null || string.IsNullOrWhiteSpace(settings.ConnectionString)
                    ? DefaultConnection
                    : settings.ConnectionString;
            }
        }

        /// <summary>Parametre oluşturur; null değerleri DBNull'a çevirir.</summary>
        public static SqlParameter P(string name, object value)
        {
            return new SqlParameter(name, value ?? DBNull.Value);
        }

        private static SqlCommand CreateCommand(SqlConnection connection, string procedureName, SqlParameter[] parameters)
        {
            var command = new SqlCommand(procedureName, connection);
            command.CommandType = CommandType.StoredProcedure;
            command.CommandTimeout = 30;
            if (parameters != null && parameters.Length > 0)
            {
                command.Parameters.AddRange(parameters);
            }
            return command;
        }

        /// <summary>
        /// Bağlantıyı açar ve uygulamadaki oturum kullanıcısını SESSION_CONTEXT'e yazar.
        /// Trigger'lar işlem günlüğüne bu adı (ör. "Ayşe Demir") kaydeder.
        /// </summary>
        private static void Prepare(SqlConnection connection)
        {
            connection.Open();
            string user = Session.KullaniciAdi;
            if (string.IsNullOrEmpty(user)) return;

            using (var command = new SqlCommand("sys.sp_set_session_context", connection))
            {
                command.CommandType = CommandType.StoredProcedure;
                command.Parameters.AddWithValue("@key", "Kullanici");
                command.Parameters.AddWithValue("@value", user);
                command.ExecuteNonQuery();
            }
        }

        /// <summary>Sonuç kümesi döndüren prosedürü çalıştırır (listeleme, ekleme/güncelleme/silme mesajı).</summary>
        public static DataTable Table(string procedureName, params SqlParameter[] parameters)
        {
            var table = new DataTable();
            using (var connection = new SqlConnection(ConnectionString))
            {
                Prepare(connection);
                using (var command = CreateCommand(connection, procedureName, parameters))
                using (var adapter = new SqlDataAdapter(command))
                {
                    adapter.Fill(table);
                }
            }
            return table;
        }

        /// <summary>Sonuç kümesi döndürmeyen prosedürü çalıştırır.</summary>
        public static void Execute(string procedureName, params SqlParameter[] parameters)
        {
            using (var connection = new SqlConnection(ConnectionString))
            {
                Prepare(connection);
                using (var command = CreateCommand(connection, procedureName, parameters))
                {
                    command.ExecuteNonQuery();
                }
            }
        }

        /// <summary>Sunucuya bağlanılıp bağlanılamadığını denetler (komut çalıştırmaz).</summary>
        public static bool TestConnection(out string error)
        {
            try
            {
                using (var connection = new SqlConnection(ConnectionString))
                {
                    connection.Open();
                }
                error = null;
                return true;
            }
            catch (Exception ex)
            {
                error = ex.Message;
                return false;
            }
        }

        /// <summary>Ekranda gösterilecek "sunucu / veri tabanı" metni.</summary>
        public static string Describe()
        {
            try
            {
                var builder = new SqlConnectionStringBuilder(ConnectionString);
                return builder.DataSource + " / " + builder.InitialCatalog;
            }
            catch
            {
                return ConnectionString;
            }
        }

        /// <summary>Bir prosedür sonucundaki Mesaj sütununu güvenli biçimde okur.</summary>
        public static string MessageOf(DataTable table, string fallback)
        {
            if (table != null && table.Rows.Count > 0 && table.Columns.Contains("Mesaj"))
            {
                string message = Convert.ToString(table.Rows[0]["Mesaj"]);
                if (!string.IsNullOrWhiteSpace(message)) return message;
            }
            return fallback;
        }
    }
}
