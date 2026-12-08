using System;
using System.IO;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace DemoEkz
{
    public static class PhotoHelper
    {
        public static readonly string Folder = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "images");

        public static string GetPath(string photo)
        {
            if (string.IsNullOrWhiteSpace(photo)) return null;
            // Поддерживаем старые имена файлов и новые относительные пути images/имя.
            return Path.Combine(Folder, Path.GetFileName(photo));
        }

        public static BitmapImage Load(string photo)
        {
            try
            {
                string path = GetPath(photo);
                if (path != null && File.Exists(path)) return ReadImage(path);
            }
            catch { }
            return new BitmapImage(new Uri("pack://application:,,,/images/picture.png"));
        }

        public static BitmapImage ReadImage(string path)
        {
            BitmapImage image = new BitmapImage();
            // OnLoad позволяет закрыть файл сразу после загрузки и затем заменить его.
            using (FileStream stream = File.OpenRead(path))
            {
                image.BeginInit();
                image.CacheOption = BitmapCacheOption.OnLoad;
                image.StreamSource = stream;
                image.EndInit();
            }
            image.Freeze();
            return image;
        }

        public static string Save(string source)
        {
            BitmapSource image = ReadImage(source);
            double scale = Math.Min(1, Math.Min(300.0 / image.PixelWidth, 200.0 / image.PixelHeight));
            if (scale < 1)
            {
                // Масштабируем с сохранением пропорций, не увеличивая маленькие фото.
                image = new TransformedBitmap(image, new ScaleTransform(scale, scale));
            }
            Directory.CreateDirectory(Folder);
            string name = Guid.NewGuid().ToString("N") + ".jpg";
            string path = Path.Combine(Folder, name);
            JpegBitmapEncoder encoder = new JpegBitmapEncoder();
            encoder.QualityLevel = 90;
            encoder.Frames.Add(BitmapFrame.Create(image));
            try
            {
                using (FileStream stream = File.Create(path)) encoder.Save(stream);
            }
            catch
            {
                if (File.Exists(path)) File.Delete(path);
                throw;
            }
            return "images/" + name;
        }

        public static void Delete(string photo)
        {
            string path = GetPath(photo);
            if (path == null) return;
            string name = Path.GetFileName(path);
            if (name.Equals("picture.png", StringComparison.OrdinalIgnoreCase) ||
                name.StartsWith("Icon.", StringComparison.OrdinalIgnoreCase)) return;
            if (File.Exists(path)) File.Delete(path);
        }
    }
}
