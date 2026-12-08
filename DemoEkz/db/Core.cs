using System;
using DemoEkz.db;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace DemoEkz
{
    internal class Core
    {
        public static Alsh_AndreyEntities1 Context = new Alsh_AndreyEntities1();

        public static Users CurrentUser;
    }
}
