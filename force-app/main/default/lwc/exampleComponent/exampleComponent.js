import { LightningElement } from 'lwc';
export default class ExampleComponent extends LightningElement {
    name = 'bhavya';
    
    handleClick(){
        this.name = 'Deepika';
    }
    lname = '';
    handleChange(event){
        this.lname = event.target.value;
    }
}