public class DML {
    public static void ins(){
        //INSERT
		Department__C dp = new Department__C();
        dp.name = 'BIO TECHNOLOGY';
        insert dp;
    }
    public static void up(){
        Department__C dd = [select id,name from Department__C where name = 'BIO TECHNOLOGY' limit 1];
        dd.name =  dd.name + ' updated';
        update dd;
	}
    public static void del(){
        department__C d = [select id,name from Department__C where name = 'BIO TECHNOLOGY' limit 1];
        delete d;
	}
}