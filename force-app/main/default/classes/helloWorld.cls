public class helloWorld {
    public static void display(){
        String name = 'ANITS';
        integer pin = 243234;
        System.debug('Hello my college name is '+name+' pin number is '+pin);
	}
    public static void example(){
        Account acc = new Account();
        acc.name = 'NRI';
        acc.Industry = 'Education';
        acc.Phone = '8374353639';
        System.debug(acc);
	}
    public static void exe2(String name,Integer age){
        System.debug('Name:' + name);
        System.debug('Age:'+ age);
    }
    public void ex3(){
        System.debug('This is a non static method');
	}
    public static void collections(){
        //LIST
        List<String> city = new List<String>();
        city.add('Los Angeles');
        city.add('California');
        city.add('New York');
        city.add('Paris');
        city.add('New York');
        System.debug(city);
        
        //SET
        Set<Integer> num = new Set<Integer>();
        num.add(10);
        num.add(20);
        num.add(10);
        num.add(30);
        System.debug(num);
        
        //MAP
        Map<Integer,String> student = new Map<Integer,String>();
        student.put(1,'Bhavya');
        student.put(2,'Deepika');
        student.put(3,'Rani');
        System.debug(student);
	}
}